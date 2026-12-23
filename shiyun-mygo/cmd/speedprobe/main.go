// speedprobe 是拾云 Windows/桌面端的下载并发测速工具。
//
// 目的：用同一个分享链接/直链，在 1/4/8/16/32/64 等并发档位下各跑一段固定时间，
// 记录平均速度、实际活跃连接数、协议和错误，从而判断某个网盘的非会员账号是
// “每连接限速”还是“账号级限速”，并据此校准默认并发档位。
//
// 它直接复用 App 的数据目录（账号、Cookie 与设置）以及 TurboDL 原生引擎，
// 不会上传任何 Cookie/直链；测速产生的临时文件在每次运行结束后删除。
//
// 用法示例（PowerShell）：
//
//	go run ./cmd/speedprobe -list-accounts
//	go run ./cmd/speedprobe -link "https://pan.quark.cn/s/xxxx" -pwd "" -conns 1,4,8,16,32,64
//	go run ./cmd/speedprobe -config speedtest.json -seconds 20 -warmup 5
//
// 需要 turbodl_engine.dll：默认会尝试 %LOCALAPPDATA%\Programs\Shiyun\turbodl_engine.dll，
// 也可以显式设置环境变量 TURBODL_ENGINE_DLL 指向安装目录或便携包目录里的 DLL。
package main

import (
	"context"
	"encoding/csv"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"net/url"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"text/tabwriter"
	"time"

	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/parser"
	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/store"
	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/turbodl"
)

type probeConfig struct {
	Cases       []probeCase `json:"cases"`
	Seconds     *int        `json:"seconds,omitempty"`
	Warmup      *int        `json:"warmup,omitempty"`
	Runs        *int        `json:"runs,omitempty"`
	BlockMB     *int        `json:"blockMB,omitempty"`
	HTTPVersion *int        `json:"httpVersion,omitempty"`
	Connections []int       `json:"connections,omitempty"`
	Adaptive    *bool       `json:"adaptive,omitempty"`
	SlowStart   *bool       `json:"slowStart,omitempty"`
	WorkDir     string      `json:"workDir,omitempty"`
}

type probeCase struct {
	Name        string            `json:"name"`
	Link        string            `json:"link"`
	Passcode    string            `json:"passcode,omitempty"`
	URL         string            `json:"url,omitempty"`
	Platform    string            `json:"platform,omitempty"`
	Headers     map[string]string `json:"headers,omitempty"`
	AccountID   string            `json:"accountId,omitempty"`
	Item        string            `json:"item,omitempty"`
	Connections []int             `json:"connections,omitempty"`
}

type headerFlags []string

func (h *headerFlags) String() string { return strings.Join(*h, "; ") }
func (h *headerFlags) Set(v string) error {
	*h = append(*h, v)
	return nil
}

type runOptions struct {
	Seconds       int
	Warmup        int
	BlockMB       int
	HTTPVersion   int
	Adaptive      bool
	SlowStart     bool
	AllowLoopback bool
	WorkDir       string
}

type target struct {
	Case         probeCase
	Resolver     *parser.Resolver
	Item         parser.ResolvedItem
	Secret       string
	AccountLabel string
	LoggedIn     bool
}

type runResult struct {
	Case            string
	Platform        string
	Account         string
	Connections     int
	Run             int
	WindowSeconds   float64
	MiBPerSec       float64
	BytesWindow     uint64
	AvgActive       float64
	PeakActive      uint32
	Protocol        string
	HTTPStatus      uint32
	NewConnections  uint64
	PeakConnections uint32
	Completed       bool
	Error           string
	Note            string
	TargetHost      string
}

func main() {
	var (
		dataDir       = flag.String("data-dir", "", "拾云数据目录；留空使用默认（%APPDATA%\\Shiyun 或便携目录 data）")
		configPath    = flag.String("config", "", "JSON 配置路径（cases 数组）")
		link          = flag.String("link", "", "网盘分享链接或直链")
		passcode      = flag.String("pwd", "", "分享提取码")
		directURL     = flag.String("url", "", "已解析的下载直链（配合 -headers / -platform 使用）")
		platform      = flag.String("platform", "direct", "直链模式下标注网盘来源（用于报表）")
		itemSelector  = flag.String("item", "", "分享内多个文件时按序号(1开始)或名称子串选择")
		accountID     = flag.String("account-id", "", "指定使用哪个账号 ID（默认用该网盘主账号）")
		connsFlag     = flag.String("conns", "1,4,8,16,32,64", "并发档位列表，逗号分隔")
		seconds       = flag.Int("seconds", 20, "每个档位的稳定测速时长（秒）")
		warmup        = flag.Int("warmup", 5, "进入稳定测速前的预热时长（秒）")
		runs          = flag.Int("runs", 1, "每个档位重复次数")
		blockMB       = flag.Int("block-mb", 16, "请求窗口大小（MiB）")
		httpVersion   = flag.Int("http-version", 1, "0=自动 1=HTTP/1.1 2=HTTP/2 3=HTTP/3")
		adaptive      = flag.Bool("adaptive", false, "启用引擎自适应并发（TransferAutoConcurrency）")
		slowStart     = flag.Bool("slow-start", false, "启用慢启动（TransferSlowStart）")
		outPath       = flag.String("out", "", "CSV 输出路径；留空自动生成 speedtest-<时间>.csv")
		workDir       = flag.String("work-dir", "", "临时测速文件目录；留空使用系统临时目录")
		dryRun        = flag.Bool("dry-run", false, "只解析并打印目标，不实际下载")
		listAccounts  = flag.Bool("list-accounts", false, "列出 App 数据目录中已登录的账号后退出")
		allowLoopback = flag.Bool("allow-loopback", false, "允许 127.0.0.1 直链（仅用于本地自测）")
		headers       headerFlags
	)
	flag.Var(&headers, "header", "直链模式的请求头，可重复：-header 'User-Agent: ...'")
	flag.Parse()

	if *listAccounts {
		st, err := store.Open(*dataDir)
		if err != nil {
			fatalf("打开数据目录失败: %v", err)
		}
		printAccounts(st)
		return
	}

	var cfg probeConfig
	if strings.TrimSpace(*configPath) != "" {
		raw, err := os.ReadFile(*configPath)
		if err != nil {
			fatalf("读取配置失败: %v", err)
		}
		if err := json.Unmarshal(raw, &cfg); err != nil {
			fatalf("解析配置失败: %v", err)
		}
	}

	setFlags := map[string]bool{}
	flag.Visit(func(f *flag.Flag) { setFlags[f.Name] = true })

	// 配置默认值，显式命令行参数优先。
	if !setFlags["seconds"] && cfg.Seconds != nil {
		*seconds = *cfg.Seconds
	}
	if !setFlags["warmup"] && cfg.Warmup != nil {
		*warmup = *cfg.Warmup
	}
	if !setFlags["runs"] && cfg.Runs != nil {
		*runs = *cfg.Runs
	}
	if !setFlags["block-mb"] && cfg.BlockMB != nil {
		*blockMB = *cfg.BlockMB
	}
	if !setFlags["http-version"] && cfg.HTTPVersion != nil {
		*httpVersion = *cfg.HTTPVersion
	}
	if !setFlags["adaptive"] && cfg.Adaptive != nil {
		*adaptive = *cfg.Adaptive
	}
	if !setFlags["slow-start"] && cfg.SlowStart != nil {
		*slowStart = *cfg.SlowStart
	}
	if !setFlags["work-dir"] && strings.TrimSpace(cfg.WorkDir) != "" {
		*workDir = cfg.WorkDir
	}
	conns, err := parseConnections(*connsFlag)
	if err != nil {
		fatalf("%v", err)
	}
	if !setFlags["conns"] && len(cfg.Connections) > 0 {
		conns = cfg.Connections
	}
	if *seconds < 1 {
		fatalf("-seconds 必须 >= 1")
	}
	if *warmup < 0 {
		fatalf("-warmup 必须 >= 0")
	}
	if *runs < 1 {
		fatalf("-runs 必须 >= 1")
	}
	if len(conns) == 0 {
		fatalf("并发档位列表为空")
	}
	if *workDir == "" {
		*workDir = filepath.Join(os.TempDir(), "shiyun-speedprobe")
	}

	cases := append([]probeCase(nil), cfg.Cases...)
	if *link != "" {
		cases = append([]probeCase{{
			Name:      "link",
			Link:      *link,
			Passcode:  *passcode,
			AccountID: *accountID,
			Item:      *itemSelector,
		}}, cases...)
	}
	if *directURL != "" {
		cases = append([]probeCase{{
			Name:      "direct",
			URL:       *directURL,
			Platform:  *platform,
			Headers:   parseHeaderFlags(headers),
			AccountID: *accountID,
		}}, cases...)
	}
	if len(cases) == 0 {
		fmt.Fprintln(os.Stderr, "没有可测速目标。请使用 -link/-url/-config，或 -list-accounts 查看账号。")
		flag.Usage()
		os.Exit(2)
	}

	st, err := store.Open(*dataDir)
	if err != nil {
		fatalf("打开数据目录失败: %v", err)
	}
	fmt.Printf("数据目录: %s\n", st.DataDir())

	ensureDLLEnv()

	out := *outPath
	if out == "" {
		out = fmt.Sprintf("speedtest-%s.csv", time.Now().Format("20060102-150405"))
	}
	if err := os.MkdirAll(filepath.Dir(absOrDot(out)), 0o755); err != nil {
		fatalf("创建输出目录失败: %v", err)
	}

	opts := runOptions{
		Seconds:       *seconds,
		Warmup:        *warmup,
		BlockMB:       *blockMB,
		HTTPVersion:   *httpVersion,
		Adaptive:      *adaptive,
		SlowStart:     *slowStart,
		AllowLoopback: *allowLoopback,
		WorkDir:       *workDir,
	}
	resolver := parser.NewResolver()
	resolver.GitHubMirrorPrefix = st.Settings().GitHubMirrorPrefix

	results := make([]runResult, 0, len(cases)*len(conns)*(*runs))
	writer, err := openCSV(out)
	if err != nil {
		fatalf("创建 CSV 失败: %v", err)
	}
	defer func() { writer.Flush() }()

	native := false
	nativeChecked := false
	for idx := range cases {
		c := cases[idx]
		if strings.TrimSpace(c.Name) == "" {
			c.Name = fmt.Sprintf("case-%d", idx+1)
		}
		if c.AccountID == "" {
			c.AccountID = *accountID
		}
		if c.Item == "" {
			c.Item = *itemSelector
		}
		if c.Passcode == "" {
			c.Passcode = *passcode
		}
		tgt, err := prepareTarget(st, resolver, c)
		if err != nil {
			fmt.Printf("\n[%s] 解析失败: %v\n", c.Name, err)
			continue
		}
		accountDesc := "未登录（游客/无 Cookie）"
		if tgt.LoggedIn {
			accountDesc = tgt.AccountLabel
		}
		fmt.Printf("\n=== 用例 %s ===\n平台: %s | 文件: %s (%s) | 账号: %s\n",
			c.Name, tgt.Item.Platform, tgt.Item.Name, humanBytes(tgt.Item.Size), accountDesc)
		if !tgt.LoggedIn && tgt.Item.Platform != "direct" {
			fmt.Println("提示: 该网盘未登录，将按游客直链测速；结果不能代表登录账号。")
		}
		if *dryRun {
			continue
		}

		caseConns := conns
		if len(c.Connections) > 0 {
			caseConns = c.Connections
		}
		for _, n := range caseConns {
			for runIdx := 1; runIdx <= *runs; runIdx++ {
				ctx, cancel := context.WithCancel(context.Background())
				rr, err := executeRun(ctx, tgt, n, runIdx, opts, st)
				cancel()
				if err != nil {
					rr = runResult{
						Case: c.Name, Platform: tgt.Item.Platform, Account: accountDesc,
						Connections: n, Run: runIdx, Error: err.Error(),
					}
				}
				if !nativeChecked {
					native = hasNativeEngine(opts)
					nativeChecked = true
					if !native {
						fmt.Println("警告: 未加载 turbodl_engine.dll，当前使用内置 Go 回退引擎；多连接/协议指标不代表线上 TurboDL。")
					}
				}
				printRow(rr)
				results = append(results, rr)
				if err := writeRow(writer, rr); err != nil {
					fmt.Fprintf(os.Stderr, "写 CSV 失败: %v\n", err)
				}
				writer.Flush()
			}
		}
	}

	printSummary(out, results)
}

func parseConnections(raw string) ([]int, error) {
	seen := map[int]bool{}
	var out []int
	for _, part := range strings.Split(raw, ",") {
		part = strings.TrimSpace(part)
		if part == "" {
			continue
		}
		n, err := strconv.Atoi(part)
		if err != nil || n < 1 || n > 512 {
			return nil, fmt.Errorf("无效并发值 %q（范围 1–512）", part)
		}
		if !seen[n] {
			seen[n] = true
			out = append(out, n)
		}
	}
	sort.Ints(out)
	return out, nil
}

func parseHeaderFlags(raw []string) map[string]string {
	out := map[string]string{}
	for _, line := range raw {
		idx := strings.Index(line, ":")
		if idx <= 0 {
			continue
		}
		out[strings.TrimSpace(line[:idx])] = strings.TrimSpace(line[idx+1:])
	}
	return out
}

func ensureDLLEnv() {
	if strings.TrimSpace(os.Getenv("TURBODL_ENGINE_DLL")) != "" {
		return
	}
	var candidates []string
	if exe, err := os.Executable(); err == nil {
		dir := filepath.Dir(exe)
		candidates = append(candidates,
			filepath.Join(dir, "turbodl_engine.dll"),
			filepath.Join(dir, "native", "windows-x86_64", "turbodl_engine.dll"),
		)
	}
	if local := os.Getenv("LOCALAPPDATA"); local != "" {
		candidates = append(candidates,
			filepath.Join(local, "Programs", "Shiyun", "turbodl_engine.dll"),
			filepath.Join(local, "Programs", "Shiyun", "native", "windows-x86_64", "turbodl_engine.dll"),
		)
	}
	if wd, err := os.Getwd(); err == nil {
		candidates = append(candidates,
			filepath.Join(wd, "turbodl_engine.dll"),
			filepath.Join(wd, "native", "windows-x86_64", "turbodl_engine.dll"),
		)
	}
	for _, p := range candidates {
		if info, err := os.Stat(p); err == nil && !info.IsDir() {
			_ = os.Setenv("TURBODL_ENGINE_DLL", p)
			fmt.Printf("TurboDL 引擎: %s\n", p)
			return
		}
	}
}

func hasNativeEngine(opts runOptions) bool {
	probeDir := filepath.Join(opts.WorkDir, "_native_probe")
	defer os.RemoveAll(probeDir)
	eng, err := turbodl.Open(turbodl.EngineOptions{
		CheckpointDir:  filepath.Join(probeDir, "cp"),
		MaxActiveTasks: 1, MaxTotalConnections: 64, BufferBudgetBytes: 16 << 20,
		AllowLoopback: opts.AllowLoopback,
	})
	if err != nil {
		return false
	}
	defer eng.Close()
	return eng.NativeLoaded()
}

func printAccounts(st *store.Store) {
	accounts := st.AllAccounts()
	fmt.Printf("数据目录: %s\n", st.DataDir())
	if len(accounts) == 0 {
		fmt.Println("没有找到已登录账号。请先在拾云 App 中登录对应网盘。")
		return
	}
	fmt.Println("已保存账号:")
	for _, a := range accounts {
		mark := ""
		if a.IsPrimary {
			mark = "  [主账号]"
		}
		fmt.Printf("  - %-10s %s%s  id=%s\n", a.Platform, a.DisplayLabel(), mark, a.ID)
	}
	fmt.Println("提示: 默认使用各网盘主账号；如需指定其它账号，用 -account-id <id>。")
}

func prepareTarget(st *store.Store, resolver *parser.Resolver, c probeCase) (*target, error) {
	if strings.TrimSpace(c.URL) != "" && strings.TrimSpace(c.Link) == "" {
		plat := strings.TrimSpace(c.Platform)
		if plat == "" {
			plat = "direct"
		}
		name := strings.TrimSpace(c.Name)
		if name == "" {
			name = "direct-url"
		}
		item := parser.ResolvedItem{
			ID:       "direct",
			Name:     guessFileName(c.URL, name),
			URL:      c.URL,
			Platform: plat,
			Headers:  c.Headers,
		}
		return &target{Case: c, Resolver: resolver, Item: item, LoggedIn: true}, nil
	}
	if strings.TrimSpace(c.Link) == "" {
		return nil, errors.New("缺少 link 或 url")
	}

	cookies := st.AllSecrets()
	var chosen *store.Account
	var chosenSecret string
	hint := parser.Detect(c.Link)
	if strings.TrimSpace(c.AccountID) != "" {
		var found bool
		for _, a := range st.AllAccounts() {
			if a.ID == c.AccountID {
				chosen = &a
				found = true
				break
			}
		}
		if !found {
			return nil, fmt.Errorf("找不到账号 ID %q", c.AccountID)
		}
		if hint != nil && hint.Platform != "" && hint.Platform != chosen.Platform {
			return nil, fmt.Errorf("账号 %s 属于 %s，与链接平台 %s 不一致", chosen.ID, chosen.Platform, hint.Platform)
		}
		sec, err := st.Decrypt(chosen.SecretEnc, "account:"+chosen.Platform)
		if err != nil {
			return nil, fmt.Errorf("解密账号凭据失败: %w", err)
		}
		chosenSecret = sec
		cookies[chosen.Platform] = sec
	}

	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	_, items, notice, err := resolver.Resolve(ctx, c.Link, c.Passcode, cookies)
	if err != nil {
		return nil, err
	}
	if notice != "" {
		fmt.Printf("解析提示: %s\n", notice)
	}
	var files []parser.ResolvedItem
	for _, it := range items {
		if it.IsDir {
			continue
		}
		files = append(files, it)
	}
	if len(files) == 0 {
		return nil, errors.New("解析结果中没有可下载文件（可能只返回了目录）")
	}
	if len(files) > 1 {
		fmt.Printf("分享内共有 %d 个文件，前几个：\n", len(files))
		limit := len(files)
		if limit > 8 {
			limit = 8
		}
		for i := 0; i < limit; i++ {
			fmt.Printf("  %d. %s (%s)\n", i+1, files[i].Name, humanBytes(files[i].Size))
		}
	}

	selected := files[0]
	if sel := strings.TrimSpace(c.Item); sel != "" {
		found := false
		if n, err := strconv.Atoi(sel); err == nil && n >= 1 && n <= len(files) {
			selected = files[n-1]
			found = true
		} else {
			for _, it := range files {
				if strings.Contains(strings.ToLower(it.Name), strings.ToLower(sel)) {
					selected = it
					found = true
					break
				}
			}
		}
		if !found {
			return nil, fmt.Errorf("未找到匹配 %q 的文件", sel)
		}
	} else if len(files) > 1 {
		// 默认选最大的文件，更贴近真实大文件下载。
		for _, it := range files[1:] {
			if it.Size > selected.Size {
				selected = it
			}
		}
		fmt.Printf("未指定 -item，默认选择最大的文件：%s (%s)\n", selected.Name, humanBytes(selected.Size))
	}

	if chosen != nil {
		if chosen.Platform != selected.Platform {
			return nil, fmt.Errorf("所选账号平台 %s 与解析结果平台 %s 不一致", chosen.Platform, selected.Platform)
		}
		return &target{
			Case: c, Resolver: resolver, Item: selected,
			Secret: chosenSecret, AccountLabel: chosen.DisplayLabel(), LoggedIn: true,
		}, nil
	}
	label, sec, ok := st.AccountSecret(selected.Platform)
	t := &target{Case: c, Resolver: resolver, Item: selected, Secret: sec, AccountLabel: label, LoggedIn: ok && sec != ""}
	return t, nil
}

func executeRun(ctx context.Context, tgt *target, conns, runIdx int, opt runOptions, st *store.Store) (runResult, error) {
	rr := runResult{
		Case: tgt.Case.Name, Platform: tgt.Item.Platform, Account: tgt.AccountLabel,
		Connections: conns, Run: runIdx,
	}

	linkCtx, cancelLink := context.WithTimeout(ctx, 30*time.Second)
	dlURL, hdrs, err := tgt.Resolver.ResolveDownloadLink(linkCtx, tgt.Secret, tgt.Item)
	cancelLink()
	if err != nil {
		return rr, fmt.Errorf("换取直链失败: %w", err)
	}
	if strings.TrimSpace(dlURL) == "" {
		return rr, errors.New("换取直链失败: 返回空地址")
	}
	mergedHeaders := make(map[string]string, len(tgt.Item.Headers)+len(hdrs))
	for k, v := range tgt.Item.Headers {
		mergedHeaders[k] = v
	}
	for k, v := range hdrs {
		mergedHeaders[k] = v
	}
	if u, err := url.Parse(dlURL); err == nil {
		rr.TargetHost = u.Host
	}

	runRoot := filepath.Join(opt.WorkDir, fmt.Sprintf("%s-c%d-r%d-%d",
		sanitizeFileName(tgt.Case.Name), conns, runIdx, time.Now().UnixNano()))
	cpDir := filepath.Join(runRoot, "cp")
	destDir := filepath.Join(runRoot, "out")
	if err := os.MkdirAll(cpDir, 0o755); err != nil {
		return rr, fmt.Errorf("创建工作目录失败: %w", err)
	}
	if err := os.MkdirAll(destDir, 0o755); err != nil {
		return rr, fmt.Errorf("创建工作目录失败: %w", err)
	}
	defer os.RemoveAll(runRoot)

	eng, err := turbodl.Open(turbodl.EngineOptions{
		CheckpointDir:       cpDir,
		MaxActiveTasks:      1,
		MaxTotalConnections: uint32(conns),
		BufferBudgetBytes:   64 << 20,
		AllowLoopback:       opt.AllowLoopback,
	})
	if err != nil {
		return rr, fmt.Errorf("打开引擎失败: %w", err)
	}

	flags := uint32(turbodl.TransferSkipFinalHash)
	if opt.Adaptive {
		flags |= turbodl.TransferAutoConcurrency
	}
	if opt.SlowStart {
		flags |= turbodl.TransferSlowStart
	}
	dlCtx, cancelDL := context.WithCancel(ctx)
	defer cancelDL()
	tid, err := eng.Submit(dlCtx, turbodl.TaskOptions{
		URL:                dlURL,
		Destination:        filepath.Join(destDir, "probe.bin"),
		StableKey:          fmt.Sprintf("speedprobe-%d-%d", conns, time.Now().UnixNano()),
		Headers:            mergedHeaders,
		Connections:        uint32(conns),
		RequestWindowBytes: uint64(maxInt(1, opt.BlockMB)) << 20,
		CooldownGroup:      "speedprobe",
		RetryCount:         2,
		ConnectTimeout:     15_000,
		ReadTimeout:        30_000,
		HTTPVersion:        uint32(clampHTTPVersion(opt.HTTPVersion)),
		TransferFlags:      flags,
	})
	if err != nil {
		eng.Close()
		return rr, fmt.Errorf("提交任务失败: %w", err)
	}

	completed := false
	var finalErr string
	var lastSnap turbodl.Snapshot
	var transferStart, measureStart time.Time
	var measureStartBytes uint64
	var peakActive uint32
	var activeSum float64
	var activeSamples int
	maxWait := time.Duration(opt.Warmup+opt.Seconds+60) * time.Second
	startedAt := time.Now()
	warmupDur := time.Duration(opt.Warmup) * time.Second
	measureDur := time.Duration(opt.Seconds) * time.Second

	for {
		if ctx.Err() != nil {
			finalErr = ctx.Err().Error()
			break
		}
		_, _ = eng.Poll(64)
		snap, qerr := eng.Query(tid)
		if qerr != nil {
			finalErr = qerr.Error()
			break
		}
		lastSnap = snap
		now := time.Now()

		if snap.State == turbodl.StateTransferring {
			if transferStart.IsZero() {
				transferStart = now
			}
		}
		if !transferStart.IsZero() && measureStart.IsZero() && now.Sub(transferStart) >= warmupDur {
			measureStart = now
			measureStartBytes = snap.DownloadedBytes
		}
		if !measureStart.IsZero() && snap.State == turbodl.StateTransferring {
			if snap.ActiveRequests > peakActive {
				peakActive = snap.ActiveRequests
			}
			activeSum += float64(snap.ActiveRequests)
			activeSamples++
		}

		switch snap.State {
		case turbodl.StateCompleted:
			completed = true
		case turbodl.StateFailed, turbodl.StateCancelled:
			finalErr = fmt.Sprintf("state=%s http=%d msg=%s", turbodl.StateLabel(snap.State), snap.HTTPStatus, strings.TrimSpace(snap.Message))
		}
		if completed || finalErr != "" {
			break
		}
		if !measureStart.IsZero() && now.Sub(measureStart) >= measureDur {
			break
		}
		if now.Sub(startedAt) > maxWait {
			finalErr = "超过最长等待时间，已中止"
			break
		}
		time.Sleep(200 * time.Millisecond)
	}

	// 读取引擎指标（失败/取消后也可能可用）。
	qm, _ := eng.QueryHTTPMetrics(tid)
	ts, _ := eng.QueryTransferStats(tid)

	// 计算窗口速度。
	rr.HTTPStatus = lastSnap.HTTPStatus
	rr.PeakActive = peakActive
	if activeSamples > 0 {
		rr.AvgActive = activeSum / float64(activeSamples)
	}
	if qm.ProtocolLabel() != "" && qm.ProtocolLabel() != "待协商" {
		rr.Protocol = qm.ProtocolLabel()
	}
	rr.NewConnections = qm.NewConnections
	rr.PeakConnections = qm.PeakConnections
	if ts.ConcurrencyTarget > 0 {
		rr.Note = fmt.Sprintf("engine_target=%d", ts.ConcurrencyTarget)
	}
	rr.Completed = completed
	rr.Error = finalErr

	windowBytes := uint64(0)
	var windowDur time.Duration
	if !measureStart.IsZero() {
		windowDur = time.Since(measureStart)
		if lastSnap.DownloadedBytes >= measureStartBytes {
			windowBytes = lastSnap.DownloadedBytes - measureStartBytes
		}
	} else if completed {
		// 文件很小或线路极快，可能在预热/进入稳定窗口前就下完了：按实际开始计全程。
		base := transferStart
		if base.IsZero() {
			base = startedAt
			rr.Note = appendNote(rr.Note, "completed_before_window")
		} else {
			rr.Note = appendNote(rr.Note, "completed_during_warmup")
		}
		windowDur = time.Since(base)
		windowBytes = lastSnap.DownloadedBytes
	} else if !transferStart.IsZero() {
		windowDur = time.Since(transferStart)
		windowBytes = lastSnap.DownloadedBytes
	}
	if windowDur < 100*time.Millisecond {
		windowDur = 100 * time.Millisecond
	}
	if windowDur > 0 {
		rr.WindowSeconds = windowDur.Seconds()
		rr.BytesWindow = windowBytes
		rr.MiBPerSec = float64(windowBytes) / (1024 * 1024) / windowDur.Seconds()
	}

	if !completed {
		_ = eng.Control(tid, turbodl.CmdCancel)
		// 给取消一点时间，避免 Close 时任务还在写盘。
		waitCancel := time.Now().Add(1500 * time.Millisecond)
		for time.Now().Before(waitCancel) {
			_, _ = eng.Poll(64)
			snap, qerr := eng.Query(tid)
			if qerr != nil || snap.State == turbodl.StateCancelled || snap.State == turbodl.StateFailed || snap.State == turbodl.StateCompleted {
				break
			}
			time.Sleep(80 * time.Millisecond)
		}
	}
	_ = eng.Forget(tid)
	_ = eng.Close()
	if !completed {
		if finalErr == "" {
			rr.Error = ""
		}
	}
	return rr, nil
}

func clampHTTPVersion(v int) int {
	if v < 0 || v > 3 {
		return 0
	}
	return v
}

func maxInt(a, b int) int {
	if a > b {
		return a
	}
	return b
}

func appendNote(base, note string) string {
	if strings.TrimSpace(base) == "" {
		return note
	}
	return base + "; " + note
}

func sanitizeFileName(s string) string {
	if s == "" {
		return "case"
	}
	var b strings.Builder
	for _, r := range s {
		switch {
		case r >= 'a' && r <= 'z', r >= 'A' && r <= 'Z', r >= '0' && r <= '9', r == '-', r == '_':
			b.WriteRune(r)
		default:
			b.WriteByte('_')
		}
	}
	out := b.String()
	if len(out) > 40 {
		out = out[:40]
	}
	return out
}

func guessFileName(rawURL, fallback string) string {
	if u, err := url.Parse(rawURL); err == nil {
		if base := filepath.Base(u.Path); base != "" && base != "." && base != "/" {
			return base
		}
	}
	return fallback
}

func absOrDot(p string) string {
	if filepath.IsAbs(p) {
		return p
	}
	wd, err := os.Getwd()
	if err != nil {
		return "."
	}
	return filepath.Join(wd, p)
}

func humanBytes(n int64) string {
	if n <= 0 {
		return "大小未知"
	}
	const unit = 1024
	if n < unit {
		return fmt.Sprintf("%d B", n)
	}
	div, exp := int64(unit), 0
	for v := n / unit; v >= unit; v /= unit {
		div *= unit
		exp++
	}
	return fmt.Sprintf("%.2f %ciB", float64(n)/float64(div), "KMGTPE"[exp])
}

func openCSV(path string) (*csv.Writer, error) {
	f, err := os.Create(path)
	if err != nil {
		return nil, err
	}
	// UTF-8 BOM，便于 Excel 直接打开中文。
	if _, err := f.WriteString("\ufeff"); err != nil {
		f.Close()
		return nil, err
	}
	w := csv.NewWriter(f)
	header := []string{
		"case", "platform", "account", "connections", "run", "window_s", "mib_per_s",
		"bytes_window", "avg_active", "peak_active", "protocol", "http_status",
		"new_connections", "peak_connections", "completed", "error", "note", "host",
	}
	if err := w.Write(header); err != nil {
		f.Close()
		return nil, err
	}
	w.Flush()
	return w, nil
}

func writeRow(w *csv.Writer, r runResult) error {
	return w.Write([]string{
		r.Case, r.Platform, r.Account, strconv.Itoa(r.Connections), strconv.Itoa(r.Run),
		fmt.Sprintf("%.2f", r.WindowSeconds), fmt.Sprintf("%.2f", r.MiBPerSec),
		strconv.FormatUint(r.BytesWindow, 10), fmt.Sprintf("%.1f", r.AvgActive),
		strconv.FormatUint(uint64(r.PeakActive), 10), r.Protocol,
		strconv.FormatUint(uint64(r.HTTPStatus), 10),
		strconv.FormatUint(r.NewConnections, 10),
		strconv.FormatUint(uint64(r.PeakConnections), 10),
		strconv.FormatBool(r.Completed), r.Error, r.Note, r.TargetHost,
	})
}

func printRow(r runResult) {
	if r.Error != "" {
		fmt.Printf("  %3d 连接 第%d次: 失败/中止  %s\n", r.Connections, r.Run, r.Error)
		return
	}
	fmt.Printf("  %3d 连接 第%d次: %7.2f MiB/s  活跃 %.1f/%d  峰值连接 %d  %s  状态=%s\n",
		r.Connections, r.Run, r.MiBPerSec, r.AvgActive, r.PeakActive, r.PeakConnections,
		orDash(r.Protocol), completedLabel(r.Completed))
}

func completedLabel(done bool) string {
	if done {
		return "已完成"
	}
	return "截断测量"
}

func orDash(s string) string {
	if strings.TrimSpace(s) == "" {
		return "-"
	}
	return s
}

func printSummary(outPath string, results []runResult) {
	fmt.Printf("\n明细已写入: %s\n", outPath)
	if len(results) == 0 {
		return
	}
	type groupKey struct {
		caseName string
		conns    int
	}
	type group struct {
		speeds []float64
		errors int
	}
	groups := map[groupKey]*group{}
	caseOrder := []string{}
	seenCase := map[string]bool{}
	for _, r := range results {
		if !seenCase[r.Case] {
			seenCase[r.Case] = true
			caseOrder = append(caseOrder, r.Case)
		}
		k := groupKey{r.Case, r.Connections}
		g := groups[k]
		if g == nil {
			g = &group{}
			groups[k] = g
		}
		if r.Error != "" {
			g.errors++
		} else {
			g.speeds = append(g.speeds, r.MiBPerSec)
		}
	}
	fmt.Println("\n汇总（仅统计成功样本）：")
	tw := tabwriter.NewWriter(os.Stdout, 0, 4, 2, ' ', 0)
	fmt.Fprintln(tw, " 用例\t连接\t样本\t失败\t平均(MiB/s)\t最快\t最慢")
	for _, caseName := range caseOrder {
		var connList []int
		seen := map[int]bool{}
		for _, r := range results {
			if r.Case == caseName && !seen[r.Connections] {
				seen[r.Connections] = true
				connList = append(connList, r.Connections)
			}
		}
		sort.Ints(connList)
		for _, c := range connList {
			g := groups[groupKey{caseName, c}]
			if g == nil {
				continue
			}
			if len(g.speeds) == 0 {
				fmt.Fprintf(tw, " %s\t%d\t0\t%d\t-\t-\t-\n", caseName, c, g.errors)
				continue
			}
			speeds := append([]float64(nil), g.speeds...)
			sort.Float64s(speeds)
			sum := 0.0
			for _, s := range speeds {
				sum += s
			}
			fmt.Fprintf(tw, " %s\t%d\t%d\t%d\t%.2f\t%.2f\t%.2f\n",
				caseName, c, len(speeds), g.errors, sum/float64(len(speeds)), speeds[len(speeds)-1], speeds[0])
		}
		// 找该用例最快档位
		bestConns, bestSpeed := 0, -1.0
		for _, c := range connList {
			g := groups[groupKey{caseName, c}]
			if g == nil || len(g.speeds) == 0 {
				continue
			}
			sum := 0.0
			for _, s := range g.speeds {
				sum += s
			}
			avg := sum / float64(len(g.speeds))
			if avg > bestSpeed {
				bestSpeed = avg
				bestConns = c
			}
		}
		if bestConns > 0 {
			fmt.Printf("  -> %s 最快档位: %d 连接 (%.2f MiB/s)\n", caseName, bestConns, bestSpeed)
		}
	}
	_ = tw.Flush()
}

func fatalf(format string, args ...any) {
	fmt.Fprintf(os.Stderr, format+"\n", args...)
	os.Exit(1)
}
