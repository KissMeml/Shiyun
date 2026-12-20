/*
 * Shiyun - 网盘分享链接解析与高速下载的 Android 应用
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
import dev.turbodl.plugin.js.JsSecretScope
import dev.turbodl.plugin.js.JsSecretStore
import com.yunget.app.data.security.AndroidKeystoreCredentialCipher
import com.yunget.app.data.security.CredentialCipher
import com.yunget.app.util.DiagLog
import java.io.File

/**
 * 插件的加密凭据存储（P2）—— [JsSecretStore] 在 Android 上的实现。
 *
 * ## 为什么用文件而不是 Room 或 SharedPreferences
 *
 * 三者都能放加密后的密文，差别在**边界**：
 *
 *  - **Room**：要加表、加 DAO、加迁移。凭据是插件自己的东西，键名与数量都由插件决定，
 *    塞进有 schema 管理的数据库等于让插件的数据影响宿主的库结构。而且这个项目
 *    已经出过一次迁移事故（2.6.17），为插件数据再冒一次风险不值得。
 *  - **SharedPreferences**：单文件、全量读写，插件的每个键都会让整份文件重写一次；
 *    而且它的文件是 XML，密文要再做一次 base64/转义。
 *  - **文件**：一个键一个文件。插件的键数量天然有限（几个 token），
 *    单键读写、互不影响、卸载时按目录删。
 *
 * ## 加密
 *
 * 复用宿主已有的 [CredentialCipher]（Android Keystore，密钥不可导出）。
 * 每个键的 `purpose` 用**存储键**（含插件命名空间前缀）—— 这样即便两个插件的
 * 键名相同，AES-GCM 的附加数据也不同，密文不能互相搬运。
 *
 * ## 与引擎侧的分工
 *
 * 引擎只定义接口（`JsSecretStore`）与命名空间规则（`JsSecretScope`），
 * 因为引擎没有一个可信的地方放密钥（详见那边的注释）。真正的加密在这里 ——
 * 这是宿主平台的职责。
 */
internal class PluginSecretStore(
    private val context: Context,
    /** 凭据落盘的根目录（`filesDir/plugins/secrets`）。 */
    private val root: File,
) : JsSecretStore {

    private companion object {
        const val TAG = "插件凭据"

        /** 可用性自检用的 purpose（与任何真实键都不会相同，因为它不是合法的插件键名格式）。 */
        const val PROBE_PURPOSE = "\u0000availability-probe"

        /** 进程内互斥锁：保护跨实例的凭据文件与 keys.txt 并发读写。 */
        val storeLock = Any()
    }

    /**
     * 用**全进程唯一**的 cipher 实例。
     *
     * 不能自己 new 一个：`cachedKey` 与「密钥被重建」的回调都按实例维护，
     * 多实例会让一处已经换了新密钥、另一处还拿着坏的，表现为随机解密失败。
     */
    private val cipher: CredentialCipher get() = AndroidKeystoreCredentialCipher.shared

    /**
     * 文件名 = 存储键的十六进制摘要。
     *
     * 为什么不像 `host.storage` 那样直接用键名当文件名：存储键含 `\u001f` 分隔符与
     * 插件的任意键名，直接落盘会带来一批文件名合法性问题（Windows 上的保留字符、
     * 长度上限、大小写不敏感的文件系统）。摘要化把这些问题一次消掉，
     * 代价只是目录里看不出键名 —— 而键名本来也不该泄露在文件名上。
     */
    private fun fileFor(scope: JsSecretScope, key: String): File {
        val storageKey = scope.storageKeyFor(key)
        val name = java.security.MessageDigest.getInstance("SHA-256")
            .digest(storageKey.toByteArray(Charsets.UTF_8))
            .joinToString("") { "%02x".format(it) }
            .take(32)
        return File(ownerDir(scope), name + ".sec")
    }

    /** 每个插件的凭据放在自己的子目录，卸载时整目录删。 */
    private fun ownerDir(scope: JsSecretScope): File =
        File(root, ownerDirName(scope))

    /**
     * 子目录名 = 插件 id 的十六进制摘要。
     *
     * 为什么不直接用插件 id：它含 `.`（合法），而目录名将来可能被别处当作路径片段使用；
     * 摘要化后是定长十六进制，没有路径语义。找目录不需要反推 id（卸载时按 scope 算摘要即可）。
     */
    private fun ownerDirName(scope: JsSecretScope): String =
        java.security.MessageDigest.getInstance("SHA-256")
            .digest(scope.ownerId().toByteArray(Charsets.UTF_8))
            .joinToString("") { "%02x".format(it) }
            .take(16)

    override fun get(scope: JsSecretScope, key: String): String? = synchronized(storeLock) {
        val f = fileFor(scope, key)
        if (!f.isFile) return null
        return runCatching { cipher.decrypt(f.readText(Charsets.UTF_8), scope.storageKeyFor(key)) }
            .onFailure {
                // 解不开（密钥被系统作废、文件被改过）——按"没有这个值"处理，
                // 让插件重新走一次登录，而不是把异常抛到 JS 里变成一句看不懂的报错。
                DiagLog.i(context, TAG, "凭据解密失败，按缺失处理：${it.javaClass.simpleName}")
            }
            .getOrNull()
    }

    override fun put(scope: JsSecretScope, key: String, value: String) = synchronized(storeLock) {
        ownerDir(scope).mkdirs()
        val target = fileFor(scope, key)
        // 先写临时文件再改名：写到一半崩溃不会留下一个"看起来存在但解不开"的文件。
        val tmp = File(target.parentFile, target.name + ".tmp")
        tmp.writeText(cipher.encrypt(value, scope.storageKeyFor(key)), Charsets.UTF_8)
        if (!tmp.renameTo(target)) {
            tmp.copyTo(target, overwrite = true)
            tmp.delete()
        }
        // 索引只在这里维护：写成功才记键名，否则 keys() 会列出一个读不到值的键。
        rememberKey(scope, key)
    }

    override fun remove(scope: JsSecretScope, key: String): Boolean = synchronized(storeLock) {
        val removed = fileFor(scope, key).takeIf { it.isFile }?.delete() ?: false
        if (removed) forgetKey(scope, key)
        return removed
    }

    override fun keys(scope: JsSecretScope): List<String> = synchronized(storeLock) {
        // 目录里全是摘要名，无法反推键名 —— 所以键名清单另存一份明文索引。
        // 索引本身不含凭据内容，泄露它等于泄露"这个插件存了哪几个键"，
        // 而那与它声明的权限是一致的公开信息。
        val index = indexFile(scope)
        if (!index.isFile) return emptyList()
        return index.readLines(Charsets.UTF_8).map { it.trim() }.filter { it.isNotEmpty() }.sorted()
    }

    override fun purgeOwner(scope: JsSecretScope) {
        synchronized(storeLock) {
            ownerDir(scope).deleteRecursively()
        }
    }

    /**
     * 后端可用性 = 加密设施能工作。
     *
     * 判定方式是**真的加解密一次**：接口上没有"你还好吗"这种自检方法，
     * 而在这里新造一个也会绕开真实路径（比如 Keystore 能打开、但特定
     * transformation 在这台设备上不可用）。用一次真实往返是最诚实的判定。
     */
    override fun isAvailable(): Boolean = runCatching {
        val probe = "availability-probe"
        cipher.decrypt(cipher.encrypt(probe, PROBE_PURPOSE), PROBE_PURPOSE) == probe
    }.getOrDefault(false)

    /** 键名索引文件（明文，只含键名）。 */
    private fun indexFile(scope: JsSecretScope): File =
        File(ownerDir(scope), "keys.txt")

    /** 维护索引：只在写入新键时追加。 */
    private fun rememberKey(scope: JsSecretScope, key: String) {
        val f = indexFile(scope)
        val existing = if (f.isFile) f.readLines(Charsets.UTF_8) else emptyList()
        if (key in existing) return
        f.parentFile?.mkdirs()
        f.writeText((existing + key).joinToString("\n"), Charsets.UTF_8)
    }

    /** 从索引里移除一个键。 */
    private fun forgetKey(scope: JsSecretScope, key: String) {
        val f = indexFile(scope)
        if (!f.isFile) return
        f.writeText(
            f.readLines(Charsets.UTF_8).filter { it != key }.joinToString("\n"),
            Charsets.UTF_8,
        )
    }
}
