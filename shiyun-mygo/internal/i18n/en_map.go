package i18n

type dynamicRule struct {
	prefix  string
	english string
}

// Keep this list ordered from most specific to most generic prefix.
var dynamicRules = []dynamicRule{
	{prefix: "检查目标路径失败：", english: "Failed to check destination path: "},
	{prefix: "上传失败：", english: "Upload failed: "},
	{prefix: "创建分享失败：", english: "Failed to create share: "},
	{prefix: "删除失败：", english: "Delete failed: "},
	{prefix: "转存失败：", english: "Save failed: "},
	{prefix: "取链失败：", english: "Failed to resolve link: "},
	{prefix: "恢复失败：", english: "Restore failed: "},
	{prefix: "已重命名为：", english: "Renamed to: "},
	{prefix: "已切换主账号：", english: "Switched primary account: "},
	{prefix: "已登录：", english: "Signed in: "},
	{prefix: "登录成功（", english: "Signed in ("},
	{prefix: "当前：", english: "Current: "},
	{prefix: "保存路径：", english: "Save path: "},
	{prefix: "大小：", english: "Size: "},
	{prefix: "限速 ", english: "Speed limit "},
	{prefix: "总速度 ", english: "Total speed "},
	{prefix: "已用 ", english: "Used "},
	{prefix: "已接收来自", english: "Received from "},
	{prefix: "已复制", english: "Copied "},
	{prefix: "已取消", english: "Cancelled "},
	{prefix: "已开启", english: "Enabled "},
	{prefix: "已关闭", english: "Disabled "},
	{prefix: "正在", english: "Working: "},
}

var enDictionary = map[string]string{
	// Navigation / tabs
	"解析": "Resolve", "网盘": "Drives", "下载": "Downloads", "设置": "Settings",
	"我的网盘": "My Drives", "下载管理": "Downloads", "下载与引擎": "Downloads & Engine",
	"网络与扩展": "Network & Extensions", "主题与外观": "Theme & Appearance",
	"备份与迁移": "Backup & Migration", "外观与通知": "Appearance & Notifications",
	"链接解析": "Link Resolver", "高速下载": "Fast Download", "关于拾云": "About Shiyun",
	"账号管理": "Accounts", "书签": "Bookmarks", "社区": "Community", "公告": "Announcements",
	"公告与社区": "Announcements & Community", "插件市场": "Plugin Market", "实时日志": "Live Logs",
	"最近解析": "Recent Resolves", "全部历史": "All History", "快捷方式": "Shortcuts",

	// Common actions
	"全部": "All", "取消": "Cancel", "刷新": "Refresh", "关闭": "Close", "保存": "Save",
	"清空": "Clear", "粘贴": "Paste", "从剪贴板粘贴": "Paste from clipboard", "复制": "Copy",
	"复制直链": "Copy direct link", "删除": "Delete", "移除": "Remove", "暂停": "Pause",
	"继续": "Resume", "重试": "Retry", "预览": "Preview", "打开": "Open", "打开目录": "Open folder",
	"打开文件": "Open file", "打开下载目录": "Open download folder", "进入目录": "Open folder",
	"完成": "Done", "确定": "OK", "是": "Yes", "否": "No", "全选": "Select all",
	"全部暂停": "Pause all", "全部开始": "Start all", "全部继续": "Resume all", "全部恢复默认": "Reset all",
	"新建任务": "New Task", "新建下载任务": "New Download", "选择下载目录": "Choose download folder",
	"登录": "Sign in", "登录并加密保存": "Sign in & save securely", "退出登录": "Sign out",
	"网页登录": "Web login", "外部浏览器打开": "Open in browser", "自动重命名": "Auto rename",
	"直接覆盖": "Overwrite", "无操作": "Do nothing", "作为新增账号保存": "Save as new account",
	"切换": "Switch", "切换主账号": "Switch primary account", "撤权": "Revoke", "检查更新": "Check for updates",
	"更新": "Update", "安装 APK": "Install APK", "校验": "Verify", "导入": "Import", "导出": "Export",
	"备份": "Backup", "恢复": "Restore", "应用": "Apply", "重置": "Reset", "搜索": "Search",
	"上传": "Upload", "手机推送": "Phone push", "发送": "Send", "完成下载": "Finish",

	// Resolve / downloads
	"开始解析": "Resolve", "提取码": "Share code", "账号": "Account", "手机号 / 用户名 / 邮箱": "Phone / username / email",
	"密码": "Password", "用户名": "Username", "未登录": "Not signed in", "已登录": "Signed in",
	"手动凭证": "Manual credentials", "未配置凭证": "No credentials", "主账号": "Primary account",
	"账号备注（可选，如：主号 / 小号）":        "Account label (optional, e.g. primary / alt)",
	"开启后保留已有账号并添加新号；关闭则覆盖当前主账号": "Keep existing accounts and add a new one; disable to replace the primary account",
	"失败自动重试": "Auto-retry on failure", "不重试": "Do not retry",
	"最大同时下载任务数": "Max concurrent downloads", "最大下载线程数": "Max download threads",
	"连接预热": "Connection warm-up", "慢启动": "Slow start", "下载保存目录": "Download folder",
	"下载引擎": "Download engine", "内置兼容": "Built-in compatibility", "系统 DNS": "System DNS",
	"自动 / 直连": "Auto / Direct", "不限速": "Unlimited", "跟随全局": "Follow global",
	"启用分网盘默认安全兜底": "Enable per-provider safe fallback", "引擎高级参数": "Advanced engine options",
	"切换快捷限速":     "Toggle speed limit",
	"暂无进行中的下载任务": "No active downloads", "暂无任务": "No tasks", "下载中": "Downloading",
	"已完成": "Completed", "已暂停": "Paused", "失败": "Failed", "等待中": "Queued",
	"平台排序": "Provider order", "隐藏未登录网盘": "Hide providers not signed in",
	"只显示已经登录的平台": "Only show signed-in providers", "官方网页网盘": "Official web drives",
	"视频与辅助凭证": "Video & auxiliary credentials", "根目录": "Root", "重新解析": "Resolve again",
	"强制刷新": "Force refresh", "解析中…": "Resolving…", "下载中…": "Downloading…",

	// Settings
	"匿名统计": "Anonymous analytics", "匿名统计已停用": "Anonymous analytics is disabled",
	"通知栏下载进度": "Download progress notification", "显示设置说明": "Show setting descriptions",
	"休眠": "Sleep", "自动关机": "Auto shutdown", "已取消自动关机": "Auto shutdown cancelled",
	"WebDAV 加密备份": "WebDAV encrypted backup", "WebDAV 应用密码": "WebDAV app password",
	"独立备份加密口令（留空默认同 WebDAV 密码）": "Separate backup passphrase (defaults to WebDAV password)",
	"重命名本地文件": "Rename local file", "已复制诊断日志": "Diagnostic logs copied",
	"检查目标路径失败": "Failed to check destination path", "剪贴板为空": "Clipboard is empty",
	"检测到剪贴板链接": "Link detected in clipboard", "已取消收藏": "Removed from bookmarks",
	"已移除账号": "Account removed", "更新内容": "What's new", "安全修复更新": "Security update",
	"微信赞赏": "WeChat tip", "支付宝赞赏": "Alipay tip", "显示主窗口": "Show main window",
	"读取目录": "Load folder", "只读模式": "Read-only", "临时转存": "Temporary save",
	"全部文件": "All files", "链接": "Link", "文本": "Text", "文件名": "File name",
	"大小": "Size", "状态": "Status", "进度": "Progress", "来源": "Source", "操作": "Actions",

	// Providers (display names shown in UI lists)
	"夸克网盘": "Quark Drive", "UC 网盘": "UC Drive", "迅雷云盘": "Xunlei Drive",
	"百度网盘": "Baidu Netdisk", "123 云盘": "123 Cloud", "139 网盘": "139 Cloud",
	"移动云盘": "China Mobile Cloud", "115 网盘": "115 Drive", "阿里云盘": "Alibaba Cloud Drive",
	"天翼云盘": "Tianyi Cloud", "腾讯微云": "Tencent Weiyun", "联通沃盘": "Unicom WoPan",
	"城通网盘": "CTFile", "光鸭网盘": "GuangYa Drive", "小飞机网盘": "FeijiPan",
	"蓝奏云": "Lanzou Cloud", "蓝奏优享": "Lanzou Premium", "哔哩哔哩": "Bilibili",
	"小红书": "Xiaohongshu", "微博": "Weibo", "快手": "Kuaishou", "抖音": "Douyin",
	"直链下载": "Direct download", "磁力链接": "Magnet link",

	// Footer / misc
	"退出拾云": "Quit Shiyun", "显示拾云主窗口": "Show Shiyun", "打开拾云社区": "Open project page",
	"开启": "On", "关闭状态": "Off", "英文": "English", "中文": "中文",
}
