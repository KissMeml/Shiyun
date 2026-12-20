package i18n

// enExtra extends the core dictionary with labels used by the desktop tabs,
// dialogs, settings pages and command palette.
var enExtra = map[string]string{
	// Brand / common nouns
	"拾云": "Shiyun", "拾云 Shiyun": "Shiyun", "拾云 Shiyun v": "Shiyun v",
	"拾云社区": "Shiyun Community", "TurboDL 下载引擎": "TurboDL Engine",
	"秒": "s", "次": "times", "个": "", "网": "Drive", "链": "Link",
	"文件夹": "Folder", "标题（可选）": "Title (optional)", "未分类": "Uncategorised",
	"输入测试链接…": "Enter a test URL…", "输入新文件名…": "Enter a new file name…",
	"分享链接 / 完整文案…": "Share link or full text…",
	"保存文件名":        "File name", "粘贴并解析": "Paste & resolve", "正在解析…": "Resolving…",
	"检查中…": "Checking…", "测试中…": "Testing…", "运行中": "Running",
	"剩余 ": "Remaining ", "当前：": "Current: ", "已用 ": "Used ", "总速度 ": "Total speed ",
	"下载目录已更新：": "Download folder updated: ", "%d 个任务": "%d tasks",
	"%d 个平台": "%d providers", "%d 次": "%d times", "%d 条连接": "%d connections",
	"%d/%d 连接": "%d/%d connections", "已删除 %d 项": "Deleted %d items",
	"限速 %g MB/s": "Limit %g MB/s", "全速（快捷限速档 %.1f MB/s）": "Unlimited (quick limit %.1f MB/s)",
	"限速中（%.1f MB/s）": "Limited (%.1f MB/s)", "全局限速已设为 %.1f MB/s": "Global speed limit set to %.1f MB/s",
	"已取消全局限速": "Global speed limit cleared", "已暂停（安全更新）": "Paused (security update)",

	// Settings labels
	"下载速度限制": "Download speed limit", "后台与通知": "Background & Notifications",
	"锁屏后保持下载": "Keep downloading when locked", "列表缩略图": "List thumbnails",
	"自动识别剪贴板": "Detect links in clipboard", "复制分享链接后自动提示解析": "Prompt to resolve after copying a share link",
	"检查 GitHub 是否有新版本可用": "Check GitHub for a new version", "导出日志": "Export logs",
	"删除全部任务": "Delete all tasks", "GitHub 网络镜像": "GitHub mirror", "自定义 DNS (DoH)": "Custom DNS (DoH)",
	"插件": "Plugins", "当前版本处于安全受限状态，插件市场已暂不可用": "Plugin market is unavailable while this version is restricted",
	"HTTP 协议策略": "HTTP protocol policy", "单任务并发连接数": "Connections per task",
	"全部任务完成后动作": "Action after all tasks finish", "系统睡眠": "System sleep", "60秒关机": "Shut down in 60s",
	"退出应用": "Quit app", "动态分片": "Dynamic chunks", "吞吐自适应": "Adaptive throughput",
	"连接超时": "Connect timeout", "读超时": "Read timeout", "连接预热": "Connection warm-up",
	"重试": "Retry", "恢复默认": "Reset to default", "正在下载更新包…": "Downloading update…",
	"SFTP 凭据与主机校验": "SFTP credentials & host verification", "SFTP 用户名": "SFTP username",
	"SFTP 密码（可选）": "SFTP password (optional)", "保存 SFTP 配置": "Save SFTP settings",
	"SFTP 配置已保存": "SFTP settings saved", "跟随系统": "Follow system", "浅色": "Light",
	"深色": "Dark", "标准": "Standard", "带头请求": "Header request", "镜像轮换": "Mirror rotation",
	"下载前预建连接并预解析 DNS，起步更快": "Pre-connect and pre-resolve DNS before downloading for a faster start",

	// Drive management
	"新建文件夹": "New folder", "上传文件": "Upload files", "刷新容量": "Refresh quota",
	"确认新建": "Create", "新建失败：": "Create failed: ", "开始上传": "Start upload",
	"重命名失败：": "Rename failed: ", "确认移动": "Confirm move", "移动失败：": "Move failed: ",
	"改名": "Rename", "转存": "Save to drive", "打开文件": "Open file",
	"打开目录": "Open folder", "根目录": "Root", "刷新": "Refresh",

	// Bookmarks / resolve history
	"添加书签": "Add bookmark", "固定到解析主页": "Pin to Resolve home", "保存书签": "Save bookmark",
	"已保存书签": "Bookmark saved", "固定主页": "Pin to home", "已固定 ★": "Pinned ★",
	"已清空解析历史": "Resolve history cleared", "暂无解析记录": "No resolve history",
	"已复制直链": "Direct link copied",

	// Community / notifications / plugins
	"开发者后台": "Developer console", "置顶": "Pinned", "标为已读": "Mark as read",
	"源名称（可选）": "Source name (optional)", "已添加自定义插件源": "Custom plugin source added",
	"安装": "Install", "重装": "Reinstall", "安装失败：": "Install failed: ",
	"启用": "Enable", "停用": "Disable", "卸载": "Uninstall",
	"详情": "Details", "打开": "Open", "校验": "Verify",
	"已取消": "Cancelled", "已开启": "Enabled", "已关闭": "Disabled", "已登录": "Signed in",

	// Command palette
	"跳转到：智能解析": "Go to: Resolve", "解析网盘、视频、GitHub 与直链": "Resolve cloud drives, video, GitHub and direct links",
	"跳转到：个人网盘": "Go to: My Drives", "浏览、搜索与管理 11 大网盘": "Browse, search and manage drives",
	"跳转到：下载队列": "Go to: Downloads", "管理 TurboDL 多协议并发任务": "Manage TurboDL concurrent tasks",
	"跳转到：设置与运维": "Go to: Settings", "引擎、代理、主题、插件与日志": "Engine, proxy, theme, plugins and logs",
	"手动输入直链 / HLS / 磁力链接": "Enter direct / HLS / magnet links manually",
	"暂停全部下载任务":            "Pause all downloads", "暂停所有活跃任务": "Pause every active task",
	"继续全部下载任务": "Resume all downloads", "恢复已暂停或失败任务": "Resume paused or failed tasks",
	"打开默认下载目录":    "Open default download folder",
	"打开分网盘并发快捷调节": "Open per-provider concurrency", "按网盘独立调高/调低或关闭兜底": "Tune concurrency per provider or disable fallback",
	"定时下载队列与自动化": "Scheduled queue & automation", "切换分类归档": "Toggle automatic sorting",
	"切换自动解压 ZIP": "Toggle ZIP auto-extract", "切换剪贴板捕获 HTTP 直链": "Toggle clipboard capture for HTTP links",
	"切换队列多选模式": "Toggle multi-select mode", "批量勾选暂停、继续或清理下载任务": "Select tasks to pause, resume or remove",
	"切换外观主题：跟随系统": "Theme: follow system", "切换外观主题：浅色": "Theme: light", "切换外观主题：深色": "Theme: dark",
	"界面放大 +10%": "Zoom in +10%", "界面缩小 -10%": "Zoom out -10%", "高清无损缩放原生界面": "Scale the native UI losslessly",
	"重置界面缩放（100%）": "Reset zoom (100%)", "恢复默认 DPI 比例": "Restore default DPI scale",
	"打开运行日志查看器": "Open live log viewer", "查看、过滤并复制诊断日志": "View, filter and copy diagnostic logs",
	"打开 WebDAV 加密备份": "Open WebDAV encrypted backup", "上传或恢复跨端配置与账号": "Upload or restore settings and accounts",
	"导出诊断包": "Export diagnostics bundle", "生成脱敏系统信息、配置、任务摘要与最新 300 条日志 ZIP": "Generate a redacted ZIP with system info, settings, task summary and the latest 300 logs",
}

func init() {
	for k, v := range enExtra {
		enDictionary[k] = v
	}
}
