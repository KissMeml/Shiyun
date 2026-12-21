/*
 * Shiyun (拾云) - A network drive share-link parser and high-speed downloader for Android.
 * Copyright (C) 2026 CYQawa
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU Affero General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU Affero General Public License for more details.
 *
 * You should have received a copy of the GNU Affero General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

package com.yunget.app.data.plugin

import android.content.Context
import android.net.Uri
import com.yunget.app.data.db.AppDatabase
import com.yunget.app.data.db.PluginInstalledEntity
import com.yunget.app.util.DiagLog
import java.io.File
import java.io.IOException
import java.security.MessageDigest
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flowOn
import dev.turbodl.plugin.js.JsSecretScope
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.withContext

/**
 * 已安装插件（对外的领域视图）：在表实体 [PluginInstalledEntity] 之上补一层
 * "这个插件现在能不能用"的现况 —— 数据库有记录不等于脚本还在
 * （用户清过数据、或脚本被安全软件删掉），列表要能把这种情况显式标出来，
 * 而不是让上层拿着一个指向不存在文件的路径去加载、再收到一个看不懂的报错。
 */
data class InstalledPlugin(
    /** 表实体原文（启停、脚本路径、摘要、信任级别等都在这里） */
    val entity: PluginInstalledEntity,
    /** 脚本文件当前是否真的在应用私有目录里 */
    val scriptExists: Boolean,
) {
    val id: String get() = entity.id
    val name: String get() = entity.name
    val version: String get() = entity.version
    val enabled: Boolean get() = entity.enabled
    val sourceKind: String get() = entity.sourceKind

    /**
     * 能力级别。**Android 上现在只有一个取值：JS**（见 [PluginLevel]）。
     *
     * 这一列没有从实体里删掉：它是已发布的 schema（迁移 `MIGRATION_21_22`），
     * 删列要动 Room 迁移，而本项目在迁移上出过事故（2.6.17）。旧版本装过的原生
     * 插件在库里会留下 `level = "native"` 的行 —— [PluginLevel.parseOrDefault]
     * 会把不认识的取值退回 [PluginLevel.DEFAULT]，于是它们按 JS 读，
     * 后续加载会以"脚本内容不是 JS"的形式明确失败，而不是静默走一条不存在的加载路径。
     */
    val level: PluginLevel get() = PluginLevel.parseOrDefault(entity.level) ?: PluginLevel.DEFAULT
    val trustLevel: String get() = entity.trustLevel
    val scriptPath: String get() = entity.scriptPath

    /** 脚本声明的能力（逗号分隔入库，这里还原成列表） */
    val declaredPermissions: List<String>
        get() = entity.declaredPermissions.split(',')
            .map { it.trim() }
            .filter { it.isNotEmpty() }

    /** 脚本文件（可能不存在，先看 [scriptExists]） */
    val scriptFile: File get() = File(entity.scriptPath)
}

/**
 * 插件管理的内核层：本地安装 / 卸载 / 启停 / 枚举，全部落 Room + 应用私有文件。
 *
 * Shiyun 不提供在线插件市场；只保留从文件、粘贴文本和编辑器导入本地 JS 插件。
 *
 * ## 落盘约定
 *
 * ```
 * filesDir/plugins/scripts/<id>_<sha8>.js   ← 可被加载的脚本（唯一允许写脚本的地方）
 * ```
 *
 * ## 安全边界（三层，缺一不可）
 *
 * 1. [PluginIds.validate]：脚本自报的 id 必须合法，否则**安装失败**（不洗、不猜、不退回派生）；
 * 2. [PluginIds.fileNameFor]：文件名只由"过滤过的 id + 脚本摘要"组成，不含任何路径语义；
 * 3. [resolveInDir]：写/删之前用 `canonicalPath` 前缀校验确认目标仍在该目录内 ——
 *    前两层都是纯函数层面的保证，这一层是唯一能挡住"符号链接/平台差异"的兜底。
 *
 * ## 线程
 *
 * 所有 suspend 方法内部切 `Dispatchers.IO`，调用方（Compose/ViewModel）不需要再包 withContext；
 * Flow 用 `flowOn(IO)` 把 `map` 里的文件探测也移出收集线程。
 *
 * ## 失败语义
 *
 * 一律返回 [Result]，**不抛给调用方**（只有取消异常会穿透 `runCatching`），
 * 并且失败都写 [DiagLog]（进 logcat 与 `filesDir/diag/diag.log`，随「导出日志」回传）——
 * "装了没生效"这类问题必须能从用户回传的日志里看出来。
 */
class PluginRepository(context: Context) {

    private val appContext = context.applicationContext

    private val db by lazy { AppDatabase.get(appContext) }
    private val installedDao by lazy { db.pluginInstalledDao() }

    // ---------------------------------------------------------------- 已安装插件

    /** 全部已安装插件（含脚本是否还在）。 */
    fun listInstalled(): Flow<List<InstalledPlugin>> =
        installedDao.observeAll()
            .map { rows -> rows.map { InstalledPlugin(it, scriptExists = isScriptPresent(it.scriptPath)) } }
            .flowOn(Dispatchers.IO)

    /** 启动健康检查只需知道有没有启用的插件，不要为了"空宿主"就初始化 QuickJS。 */
    suspend fun hasEnabledPlugins(): Boolean = withContext(Dispatchers.IO) {
        installedDao.getAllBlocking().any { it.enabled }
    }

    /** 单个插件（找不到返回 null）。 */
    suspend fun getInstalled(id: String): InstalledPlugin? = withContext(Dispatchers.IO) {
        installedDao.getById(id)?.let { InstalledPlugin(it, scriptExists = isScriptPresent(it.scriptPath)) }
    }

    /**
     * 粘贴导入：把脚本文本写进私有目录并入库。
     *
     * id 规则：脚本 `defineMeta({id})` / `plugin.id = '...'` 声明优先；
     * 声明了但**不合法直接失败**（不静默退回文件名派生）；没声明才 [PluginIds.deriveFromFileName]。
     *
     * @param fileName 原始文件名（用于派生 id / 兜底展示名），可为 null
     * @return 成功时返回插件 id
     */
    suspend fun installFromText(script: String, fileName: String? = null): Result<String> =
        install(
            script = script,
            fileName = fileName,
            sourceUri = null,
            sourceKind = if (fileName.isNullOrBlank()) {
                PluginInstalledEntity.SOURCE_PASTE
            } else {
                PluginInstalledEntity.SOURCE_FILE
            },
        )

    /**
     * 从 SAF uri 导入：读出文本后走 [installFromText] 的同一条链路
     * （id 校验、防穿越命名、落盘、入库只有一份实现）。
     *
     * 与粘贴导入的唯一区别是 `sourceUri` **存真实 uri**：脚本来源要可追溯
     * （"这个插件是从哪个文件来的"），将来"从原位置重新导入/更新"也靠它。
     */
    suspend fun installFromFile(uri: Uri): Result<String> = withContext(Dispatchers.IO) {
        runCatching { readTextUri(uri) }.fold(
            onSuccess = { text ->
                install(
                    script = text,
                    fileName = uri.lastPathSegment,
                    sourceUri = uri.toString(),
                    sourceKind = PluginInstalledEntity.SOURCE_FILE,
                )
            },
            onFailure = { t ->
                DiagLog.i(appContext, TAG, "读取插件文件失败（$uri）：${t.javaClass.simpleName} ${t.message.orEmpty()}")
                Result.failure(t)
            },
        )
    }

    /**
     * 安装的**唯一实现**：[installFromText] / [installFromFile] 只负责决定
     * 「id 从哪来、来源怎么记」，落盘与入库逻辑在此，避免两条链路各自演化出安全差异。
     */
    private suspend fun install(
        script: String,
        fileName: String?,
        sourceUri: String?,
        sourceKind: String,
    ): Result<String> =
        withContext(Dispatchers.IO) {
            runCatching {
                if (script.isBlank()) throw IllegalArgumentException("脚本内容为空")

                val id = resolveId(script, fileName)
                val sha256 = sha256Hex(script.toByteArray(Charsets.UTF_8))
                val target = scriptFileFor(id, sha256.take(8))

                // 先落盘、再写库：库里出现记录时脚本一定已经可读，避免"记录在但文件不在"的中间态
                target.parentFile?.mkdirs()
                target.writeText(script, Charsets.UTF_8)

                val previous = installedDao.getById(id)
                val now = System.currentTimeMillis()
                val meta = PluginIds.defineMetaBody(script)
                val displayName = PluginIds.stringField(meta, "name")
                    ?: fileName?.trim()?.takeIf { it.isNotEmpty() }
                    ?: id
                val entity = PluginInstalledEntity(
                    id = id,
                    name = displayName,
                    version = PluginIds.stringField(meta, "version") ?: "",
                    sourceUri = sourceUri.orEmpty(),
                    sourceKind = sourceKind,
                    // 重复导入保持原级别：升级前的行可能留着 `native`，一次文本重导不该
                    // 悄悄把它洗成别的值（这一列现在唯一的合法取值是 `js`，但旧数据仍在）。
                    level = previous?.level ?: "",
                    manifestJson = "",
                    scriptPath = target.absolutePath,
                    scriptSha256 = sha256,
                    // 重复导入保持原来的启停状态：用户手动关掉的插件不该因为"再导一次"被悄悄打开
                    enabled = previous?.enabled ?: true,
                    declaredPermissions = PluginIds
                        .stringListField(PluginIds.requiresBody(script), "permissions")
                        .joinToString(","),
                    trustLevel = previous?.trustLevel ?: PluginInstalledEntity.TRUST_UNTRUSTED,
                    installedAt = previous?.installedAt ?: now,
                    updatedAt = now,
                    lastError = "",
                )
                installedDao.upsert(entity)

                // 版本变化会让文件名里的 sha 段变化 → 旧文件成为孤儿，这里顺手清掉（失败只记日志）
                previous?.scriptPath?.takeIf { it.isNotBlank() && it != target.absolutePath }
                    ?.let { deletePluginFileQuietly(it) }

                DiagLog.i(
                    appContext,
                    TAG,
                    "已安装插件 $id（${entity.name} ${entity.version}）→ ${target.name}，" +
                        "来源=${entity.sourceKind}，声明能力=[${entity.declaredPermissions}]",
                )
                id
            }.onFailure {
                DiagLog.i(appContext, TAG, "安装插件失败（${fileName ?: "粘贴文本"}）：${it.javaClass.simpleName} ${it.message.orEmpty()}")
            }
        }

    // ---------------------------------------------------------------- 启用 / 卸载 / 错误

    /** 启用 / 停用（不改脚本文件，只改加载开关）。 */
    suspend fun setEnabled(id: String, enabled: Boolean): Result<Unit> = withContext(Dispatchers.IO) {
        runCatching {
            if (installedDao.getById(id) == null) throw IllegalArgumentException("插件不存在：$id")
            installedDao.updateEnabled(id, enabled, System.currentTimeMillis())
            DiagLog.i(appContext, TAG, "插件 ${if (enabled) "启用" else "停用"}：$id")
        }.onFailure { DiagLog.i(appContext, TAG, "切换插件状态失败（$id）：${it.message.orEmpty()}") }
    }

    /**
     * 卸载插件。
     *
     * @param deleteScript 是否同时删除私有目录里的脚本文件（默认删；传 false 用于"先摘记录、后清理"）
     */
    suspend fun uninstall(id: String, deleteScript: Boolean = true): Result<Unit> =
        withContext(Dispatchers.IO) {
            runCatching {
                val row = installedDao.getById(id) ?: throw IllegalArgumentException("插件不存在：$id")
                installedDao.delete(id)
                if (deleteScript) deletePluginFileQuietly(row.scriptPath)
                // 凭据必须一并清掉（P2）：留着一份再也访问不到的加密数据，既占空间
                // 也是个隐患 —— 用户以为卸载就清干净了。放在删库之后：即便这里失败，
                // 插件记录已经没了，残留的凭据也读不出来（命名空间随 id 一起消失）。
                runCatching {
                    PluginSecretStore(appContext, File(appContext.filesDir, PluginIds.SECRETS_DIR))
                        .purgeOwner(JsSecretScope.of(id))
                }.onFailure {
                    DiagLog.i(appContext, TAG, "清理插件凭据失败（$id）：${it.message.orEmpty()}")
                }
                DiagLog.i(appContext, TAG, "已卸载插件 $id（删除脚本=${deleteScript}）")
            }.onFailure { DiagLog.i(appContext, TAG, "卸载插件失败（$id）：${it.message.orEmpty()}") }
        }

    /** 记录一次加载/校验失败（供插件列表展示"为什么没生效"）。 */
    suspend fun recordLoadError(id: String, error: String): Result<Unit> = withContext(Dispatchers.IO) {
        runCatching { installedDao.updateLastError(id, error, System.currentTimeMillis()) }
    }

    // ---------------------------------------------------------------- 给运行时的同步访问口
    //
    // 下面两个是**同步**版本，只给 [PluginRuntime] 用：它在一个 `mutex` 保护的代码块里
    // 装载/卸载插件，而那段代码本身可能是从 Dispatchers.IO 调进来的（`start()` 会包一层
    // withContext(IO)）。在那里再调上面的 suspend 版本会让"装载"这件事横跨两个调度边界，
    // 期间状态可能被并发的启停操作改掉 —— 装载决策必须基于一个确定快照。
    //
    // 它们**不做** Dispatchers 切换，所以调用方必须已经在 IO 线程上（[PluginRuntime] 保证了
    // 这一点）。名字带 Blocking 就是在提醒这件事。

    /**
     * 读一次已安装插件的快照（含脚本是否还在）。
     *
     * @param onlyId 只取这一个（找不到返回 null）；传 null 取全部
     */
    fun installedNow(onlyId: String? = null): List<InstalledPlugin> = if (onlyId != null) {
        installedDao.getByIdBlocking(onlyId)?.let {
            listOf(InstalledPlugin(it, scriptExists = isScriptPresent(it.scriptPath)))
        } ?: emptyList()
    } else {
        installedDao.getAllBlocking().map {
            InstalledPlugin(it, scriptExists = isScriptPresent(it.scriptPath))
        }
    }

    /**
     * 记一次加载失败（同步版）。失败**不上抛**：调用方正在装载流程里，
     * "把错误记下来"这件事本身失败不该掩盖原始错误。
     */
    fun recordLoadErrorBlocking(id: String, error: String) {
        runCatching { installedDao.updateLastErrorBlocking(id, error, System.currentTimeMillis()) }
    }

    // ---------------------------------------------------------------- 内部：id 与路径

    /**
     * 决定插件 id：脚本声明优先，声明了就必须合法（否则失败）；
     * 没声明才从文件名派生（[PluginIds.deriveFromFileName] 保证结果合法）。
     */
    private fun resolveId(script: String, fileName: String?): String {
        val declared = PluginIds.extractDeclaredId(script)
        if (declared != null) {
            return PluginIds.validate(declared)
                ?: throw IllegalArgumentException(
                    "插件声明的 id 不合法：$declared（只允许 a-z0-9.- ，长度 ${PluginIds.MIN_LENGTH}..${PluginIds.MAX_LENGTH}）",
                )
        }
        return PluginIds.deriveFromFileName(fileName)
    }

    private fun scriptsDir(): File = File(appContext.filesDir, PluginIds.SCRIPTS_DIR)

    /**
     * 遗留的 L2 插件包目录（`filesDir/plugins/native`）。
     *
     * **不主动创建、不主动删除**，只是在清理时把它也认作"允许删的目录"之一：
     * 旧版本装过原生插件的用户，库里会留着指向该目录的 `scriptPath`，
     * 删记录时若不认这个目录，那条 jar 会永远留在私有目录里（几 MB 的死数据，
     * 且用户以为卸载就清干净了）。这是**只读识别**，不是恢复一条写入路径。
     */
    private fun legacyNativeDir(): File = File(appContext.filesDir, LEGACY_NATIVE_DIR)

    /** 脚本落盘路径：目录 + `PluginIds.fileNameFor` + canonicalPath 前缀校验。 */
    private fun scriptFileFor(id: String, sha8: String): File {
        val dir = scriptsDir()
        return resolveInDir(dir, PluginIds.fileNameFor(id, sha8))
    }

    /**
     * 防目录穿越的**唯一权威实现**：把目标规范化（`canonicalPath` 会解开 `.` / `..` / 符号链接），
     * 再确认它确实是 [dir] 的直接子项。
     *
     * 只在字符串层面比较前缀是不够的（`/a/scripts-evil` 也以 `/a/scripts` 开头），
     * 所以这里同时要求 `parentFile` 就是目标目录本身。
     */
    private fun resolveInDir(dir: File, fileName: String): File {
        if (!dir.exists() && !dir.mkdirs()) throw IOException("无法创建目录：$dir")
        val canonicalDir = dir.canonicalFile
        val target = File(dir, fileName).canonicalFile
        val prefix = canonicalDir.path + File.separator
        if (!target.path.startsWith(prefix) || target.parentFile?.canonicalPath != canonicalDir.path) {
            throw SecurityException("拒绝越界写入：$fileName 不在 $canonicalDir 内")
        }
        return target
    }

    /**
     * 删除插件脚本文件；**只允许删 scripts 目录（以及遗留的 native 目录）内的直接子项**，
     * 失败只记日志（不打断卸载流程）。
     *
     * 为什么还认 `native/`：见 [legacyNativeDir] —— 旧版本装过的原生插件在库里留着指向
     * 那里的路径，不认它就会把那些 jar 永远留在用户的私有目录里。
     */
    private fun deletePluginFileQuietly(path: String) {
        if (path.isBlank()) return
        runCatching {
            val target = File(path).canonicalFile
            val insideAllowedDir = listOf(scriptsDir(), legacyNativeDir()).any { dir ->
                dir.canonicalFile.let { target.parentFile?.canonicalPath == it.path }
            }
            if (!insideAllowedDir) {
                DiagLog.i(appContext, TAG, "拒绝删除插件目录外的文件：$path")
                return
            }
            if (target.isFile && !target.delete()) {
                DiagLog.i(appContext, TAG, "插件文件删除失败：$path")
            }
        }.onFailure { DiagLog.i(appContext, TAG, "删除插件文件异常：${it.message.orEmpty()}") }
    }

    private fun isScriptPresent(path: String): Boolean =
        path.isNotBlank() && runCatching { File(path).isFile }.getOrDefault(false)

    // ---------------------------------------------------------------- 内部：IO / 文本

    /** 单次导入的字节上限：脚本是纯文本，超过这个量级只可能是选错了文件。 */
    private val maxScriptBytes = 4L * 1024 * 1024

    /** 读取 SAF 文本（带上限，避免误选大文件把内存吃满）。 */
    private fun readTextUri(uri: Uri): String {
        val stream = appContext.contentResolver.openInputStream(uri)
            ?: throw IOException("无法打开：$uri")
        return stream.use { input ->
            val buffer = ByteArray(64 * 1024)
            val out = java.io.ByteArrayOutputStream()
            var total = 0L
            while (true) {
                val read = input.read(buffer)
                if (read <= 0) break
                total += read
                if (total > maxScriptBytes) throw IOException("脚本超过 ${maxScriptBytes / 1024 / 1024}MB 上限")
                out.write(buffer, 0, read)
            }
            out.toString(Charsets.UTF_8.name())
        }
    }

    /**
     * 写文本到已知安全路径。
     *
     * 路径**必须**已经过 [resolveInDir]（调用方负责）—— 这里不再校验一次，
     * 是为了让"防穿越"只有一个权威实现，而不是两处各自判断、日后其中一处被改坏。
     */
    private fun writeText(target: File, text: String) {
        target.parentFile?.mkdirs()
        target.writeText(text, Charsets.UTF_8)
    }

    private fun sha256Hex(bytes: ByteArray): String =
        MessageDigest.getInstance("SHA-256").digest(bytes)
            .joinToString("") { (it.toInt() and 0xFF).toString(16).padStart(2, '0') }

    private companion object {

        /**
         * 遗留的 L2 插件包目录名。**只用于清理**，不再有任何写入路径指向它 ——
         * 保留这个常量是为了让 [legacyNativeDir] 的用途一眼可见（它是一份兼容残留，
         * 不是一条还在用的约定）。
         */
        const val LEGACY_NATIVE_DIR = "plugins/native"

        const val TAG = "插件"
    }
}
