package core

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strings"
	"time"

	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/parser"
)

// ShareCreatedResult is returned by CreateShareLink to callers.
type ShareCreatedResult struct {
	URL      string
	Passcode string
}

// CreateShareLink creates a share link for selected drive items. It extends the
// base parser implementation with UC, 123, 139 and GuangYa while keeping the
// upstream five providers untouched.
func (c *Core) CreateShareLink(platform, cookie, itemsJSON, passcode string, expireDays int) (string, error) {
	var items []parser.ResolvedItem
	if err := json.Unmarshal([]byte(itemsJSON), &items); err != nil {
		return "", err
	}
	platform = strings.ToLower(strings.TrimSpace(platform))
	if expireDays <= 0 {
		expireDays = 7
	}
	if len(items) == 0 {
		return "", fmt.Errorf("请先选择要分享的文件")
	}
	if strings.TrimSpace(cookie) == "" {
		return "", fmt.Errorf("请先登录 %s 账号", platform)
	}
	ctx, cancel := withTimeout(70)
	defer cancel()
	r := parser.NewResolver()
	if platform == "uc" || platform == "pan123" || platform == "c139" || platform == "guangya" {
		res, err := createExtraShare(ctx, r, platform, cookie, items, passcode, expireDays)
		if err != nil {
			return "", err
		}
		raw, _ := json.Marshal(struct {
			URL      string `json:"url"`
			Passcode string `json:"passcode"`
		}{URL: res.URL, Passcode: res.Passcode})
		return string(raw), nil
	}
	days := expireDays
	res, err := r.CreateShareLink(ctx, platform, cookie, items, passcode, days)
	if err != nil {
		return "", err
	}
	raw, _ := json.Marshal(struct {
		URL      string `json:"url"`
		Passcode string `json:"passcode"`
	}{URL: res.URL, Passcode: res.Passcode})
	return string(raw), nil
}

func createExtraShare(ctx context.Context, r *parser.Resolver, platform, cookie string, items []parser.ResolvedItem, passcode string, expireDays int) (*ShareCreatedResult, error) {
	switch platform {
	case "uc":
		return createUCShare(ctx, r, cookie, items, passcode, expireDays)
	case "pan123":
		return createPan123Share(ctx, r, cookie, items, passcode, expireDays)
	case "c139":
		return createC139Share(ctx, r, cookie, items, expireDays)
	case "guangya":
		return createGuangYaShare(ctx, r, cookie, items, passcode, expireDays)
	default:
		return nil, fmt.Errorf("%s 暂不支持创建分享", platform)
	}
}

func createUCShare(ctx context.Context, r *parser.Resolver, cookie string, items []parser.ResolvedItem, passcode string, expireDays int) (*ShareCreatedResult, error) {
	fids := make([]string, 0, len(items))
	for _, it := range items {
		fids = append(fids, it.ID)
	}
	expType := 1
	switch expireDays {
	case 1:
		expType = 2
	case 7:
		expType = 3
	case 30:
		expType = 4
	}
	bodyMap := map[string]any{
		"fid_list":     fids,
		"title":        items[0].Name,
		"url_type":     1,
		"expired_type": expType,
	}
	if strings.TrimSpace(passcode) != "" {
		bodyMap["url_type"] = 2
		bodyMap["passcode"] = strings.TrimSpace(passcode)
		bodyMap["public_search"] = 0
	} else {
		bodyMap["public_search"] = 1
	}
	raw, _ := json.Marshal(bodyMap)
	req, _ := http.NewRequestWithContext(ctx, http.MethodPost, "https://pc-api.uc.cn/1/clouddrive/share?pr=UCBrowser&fr=pc", bytes.NewReader(raw))
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Cookie", cookie)
	req.Header.Set("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36")
	resp, err := r.Client.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	var qr struct {
		Data struct {
			TaskID  string `json:"task_id"`
			ShareID string `json:"share_id"`
		} `json:"data"`
	}
	_ = json.NewDecoder(io.LimitReader(resp.Body, 1<<20)).Decode(&qr)
	shareID := qr.Data.ShareID
	if shareID == "" && qr.Data.TaskID != "" {
		for i := 0; i < 12; i++ {
			select {
			case <-ctx.Done():
				return nil, ctx.Err()
			case <-time.After(700 * time.Millisecond):
			}
			tu := "https://pc-api.uc.cn/1/clouddrive/task?pr=UCBrowser&fr=pc&task_id=" + url.QueryEscape(qr.Data.TaskID)
			rt, _ := http.NewRequestWithContext(ctx, http.MethodGet, tu, nil)
			rt.Header.Set("Cookie", cookie)
			rt.Header.Set("User-Agent", "Mozilla/5.0")
			if rsp, err := r.Client.Do(rt); err == nil {
				var tr struct {
					Data struct {
						ShareID string `json:"share_id"`
					} `json:"data"`
				}
				_ = json.NewDecoder(io.LimitReader(rsp.Body, 1<<20)).Decode(&tr)
				rsp.Body.Close()
				if tr.Data.ShareID != "" {
					shareID = tr.Data.ShareID
					break
				}
			}
		}
	}
	if shareID == "" {
		return nil, fmt.Errorf("UC 创建分享未返回 share_id")
	}
	raw2, _ := json.Marshal(map[string]string{"share_id": shareID})
	req2, _ := http.NewRequestWithContext(ctx, http.MethodPost, "https://pc-api.uc.cn/1/clouddrive/share/password?pr=UCBrowser&fr=pc", bytes.NewReader(raw2))
	req2.Header.Set("Content-Type", "application/json")
	req2.Header.Set("Cookie", cookie)
	req2.Header.Set("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36")
	resp2, err := r.Client.Do(req2)
	if err != nil {
		return nil, err
	}
	defer resp2.Body.Close()
	var pr struct {
		Data struct {
			ShareURL string `json:"share_url"`
			Passcode string `json:"passcode"`
		} `json:"data"`
	}
	_ = json.NewDecoder(io.LimitReader(resp2.Body, 1<<20)).Decode(&pr)
	if pr.Data.ShareURL == "" {
		return nil, fmt.Errorf("UC 未返回分享链接")
	}
	return &ShareCreatedResult{URL: pr.Data.ShareURL, Passcode: pr.Data.Passcode}, nil
}

func createPan123Share(ctx context.Context, r *parser.Resolver, cookie string, items []parser.ResolvedItem, passcode string, expireDays int) (*ShareCreatedResult, error) {
	token := strings.TrimPrefix(strings.TrimSpace(cookie), "Bearer ")
	body := map[string]any{
		"driveId":            0,
		"shareName":          items[0].Name,
		"event":              "shareCreate",
		"fileNum":            len(items),
		"shareModality":      4,
		"trafficLimitSwitch": 1,
		"trafficLimit":       0,
		"trafficSwitch":      1,
		"fillPwdSwitch":      0,
		"expiration":         fmt.Sprintf("%d", expireDays),
	}
	ids := make([]int64, 0, len(items))
	for _, it := range items {
		var id int64
		_, _ = fmt.Sscanf(it.ID, "%d", &id)
		ids = append(ids, id)
	}
	if len(ids) == 1 {
		body["fileIdList"] = ids[0]
	} else {
		body["fileIdList"] = ids
	}
	if strings.TrimSpace(passcode) != "" {
		body["sharePwd"] = strings.TrimSpace(passcode)
	}
	raw, _ := json.Marshal(body)
	ts := time.Now().Unix()
	signKey, signVal := parser.Pan123MakeSign("/b/api/share/create", ts)
	u := fmt.Sprintf("https://yun.123pan.cn/b/api/share/create?%s=%s", signKey, signVal)
	req, _ := http.NewRequestWithContext(ctx, http.MethodPost, u, bytes.NewReader(raw))
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer "+token)
	req.Header.Set("Platform", "web")
	req.Header.Set("App-Version", "3")
	req.Header.Set("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36")
	resp, err := r.Client.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	var res struct {
		Code    int    `json:"code"`
		Message string `json:"message"`
		Data    struct {
			ShareKey      string `json:"ShareKey"`
			ShareLinkList struct {
				List    []string `json:"list"`
				StandBy string   `json:"standBy"`
			} `json:"shareLinkList"`
		} `json:"data"`
	}
	_ = json.NewDecoder(io.LimitReader(resp.Body, 1<<20)).Decode(&res)
	if res.Code != 0 {
		return nil, fmt.Errorf("123 云盘创建分享失败：%s", res.Message)
	}
	if res.Data.ShareKey == "" {
		return nil, fmt.Errorf("123 云盘创建分享未返回 ShareKey")
	}
	shareURL := ""
	if len(res.Data.ShareLinkList.List) > 0 {
		shareURL = res.Data.ShareLinkList.List[0]
	}
	if shareURL == "" {
		shareURL = res.Data.ShareLinkList.StandBy
	}
	if shareURL == "" {
		shareURL = "https://www.123pan.com/s/" + res.Data.ShareKey
	}
	return &ShareCreatedResult{URL: shareURL, Passcode: strings.TrimSpace(passcode)}, nil
}

func createC139Share(ctx context.Context, r *parser.Resolver, cookie string, items []parser.ResolvedItem, expireDays int) (*ShareCreatedResult, error) {
	coIDs := make([]string, 0, len(items))
	caIDs := make([]string, 0, len(items))
	for _, it := range items {
		coIDs = append(coIDs, it.ID)
		caIDs = append(caIDs, "/"+it.ID)
	}
	period := expireDays
	reqBody := map[string]any{
		"getOutLinkReq": map[string]any{
			"subLinkType":   0,
			"encrypt":       1,
			"coIDLst":       coIDs,
			"caIDLst":       caIDs,
			"pubType":       1,
			"dedicatedName": items[0].Name,
			"periodUnit":    1,
			"period":        period,
			"viewerLst":     []any{},
			"extInfo":       map[string]any{"isWatermark": 0, "shareChannel": "3001"},
		},
	}
	plain, _ := json.Marshal(reqBody)
	req, _ := http.NewRequestWithContext(ctx, http.MethodPost,
		"https://yun.139.com/orchestration/personalCloud-rebuild/outlink/v1.0/getOutLink",
		bytes.NewReader(plain))
	req.Header.Set("Content-Type", "application/json;charset=UTF-8")
	req.Header.Set("Authorization", cookie)
	req.Header.Set("mcloud-sign", parser.C139SignHeaderPublic(string(plain)))
	req.Header.Set("x-yun-channel-source", "10000034")
	req.Header.Set("x-yun-app-channel", "10000034")
	req.Header.Set("x-huawei-channelSrc", "10000034")
	req.Header.Set("mcloud-version", "7.17.9")
	req.Header.Set("mcloud-client", "10701")
	req.Header.Set("mcloud-channel", "1000101")
	req.Header.Set("mcloud-route", "001")
	req.Header.Set("x-yun-module-type", "100")
	req.Header.Set("x-yun-api-version", "v1")
	req.Header.Set("x-yun-svc-type", "1")
	req.Header.Set("x-SvcType", "1")
	req.Header.Set("caller", "web")
	req.Header.Set("x-inner-ntwk", "2")
	req.Header.Set("CMS-DEVICE", "default")
	req.Header.Set("x-m4c-src", "10002")
	req.Header.Set("x-m4c-caller", "PC")
	req.Header.Set("X-Deviceinfo", "||9|7.17.9|chrome|116.0.0.0|2cdaf7ada9e353c70eba99092e177991||windows 10||zh-CN|||")
	req.Header.Set("x-yun-client-info", "||9|7.17.9|chrome|116.0.0.0|2cdaf7ada9e353c70eba99092e177991||windows 10||zh-CN|||dW5kZWZpbmVk||")
	req.Header.Set("INNER-HCY-ROUTER-HTTPS", "1")
	req.Header.Set("Sec-Fetch-Site", "same-site")
	req.Header.Set("Sec-Fetch-Mode", "cors")
	req.Header.Set("Sec-Fetch-Dest", "empty")
	req.Header.Set("X-Requested-With", "mark.via")
	req.Header.Set("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36")
	req.Header.Set("Origin", "https://yun.139.com")
	req.Header.Set("Referer", "https://yun.139.com/")
	req.Header.Set("Accept", "application/json, text/plain, */*")
	for _, kv := range strings.Split(cookie, ";") {
		kv = strings.TrimSpace(kv)
		if strings.HasPrefix(strings.ToLower(kv), "skey=") {
			req.Header.Set("mcloud-skey", strings.TrimPrefix(kv, "skey="))
			break
		}
	}
	resp, err := r.Client.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	var out struct {
		Success bool   `json:"success"`
		Code    string `json:"code"`
		Message string `json:"message"`
		Desc    string `json:"desc"`
		Data    struct {
			GetOutLinkRes struct {
				GetOutLinkResSet []struct {
					LinkURL string `json:"linkUrl"`
					Passwd  string `json:"passwd"`
					LinkID  string `json:"linkID"`
				} `json:"getOutLinkResSet"`
			} `json:"getOutLinkRes"`
		} `json:"data"`
	}
	_ = json.NewDecoder(io.LimitReader(resp.Body, 1<<20)).Decode(&out)
	if !out.Success || (out.Code != "" && out.Code != "0" && out.Code != "0000") {
		msg := out.Message
		if msg == "" {
			msg = out.Desc
		}
		if msg == "" {
			msg = fmt.Sprintf("HTTP %d", resp.StatusCode)
		}
		return nil, fmt.Errorf("中国移动云盘创建分享失败：%s", msg)
	}
	set := out.Data.GetOutLinkRes.GetOutLinkResSet
	if len(set) == 0 || set[0].LinkURL == "" {
		return nil, fmt.Errorf("中国移动云盘创建分享未返回链接")
	}
	return &ShareCreatedResult{URL: set[0].LinkURL, Passcode: set[0].Passwd}, nil
}

func createGuangYaShare(ctx context.Context, r *parser.Resolver, cookie string, items []parser.ResolvedItem, passcode string, expireDays int) (*ShareCreatedResult, error) {
	accessToken := strings.TrimPrefix(strings.TrimSpace(cookie), "Bearer ")
	ids := make([]string, 0, len(items))
	for _, it := range items {
		ids = append(ids, it.ID)
	}
	code := strings.TrimSpace(passcode)
	body := map[string]any{
		"fileIds":          ids,
		"title":            items[0].Name,
		"validateDuration": expireDays,
		"shareType":        0,
		"code":             code,
		"autoFillCode":     false,
		"trafficLimit":     "0",
		"maxRestoreCount":  0,
		"downloadType":     1,
	}
	if code != "" {
		body["shareType"] = 1
	}
	raw, _ := json.Marshal(body)
	req, _ := http.NewRequestWithContext(ctx, http.MethodPost, "https://api.guangyapan.com/userres/v1/share_file", bytes.NewReader(raw))
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer "+accessToken)
	req.Header.Set("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36")
	resp, err := r.Client.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	var res struct {
		Code    any    `json:"code"`
		Message string `json:"message"`
		Data    struct {
			ShareURL string `json:"shareUrl"`
			ShareID  string `json:"shareId"`
			ID       string `json:"id"`
			Code     string `json:"code"`
		} `json:"data"`
	}
	_ = json.NewDecoder(io.LimitReader(resp.Body, 1<<20)).Decode(&res)
	if res.Message != "" && res.Data.ShareURL == "" && res.Data.ShareID == "" && res.Data.ID == "" {
		return nil, fmt.Errorf("光鸭创建分享失败：%s", res.Message)
	}
	shareID := res.Data.ShareID
	if shareID == "" {
		shareID = res.Data.ID
	}
	shareURL := res.Data.ShareURL
	if shareURL == "" && shareID != "" {
		shareURL = "https://www.guangyapan.com/s/" + shareID
	}
	if shareURL == "" {
		return nil, fmt.Errorf("光鸭创建分享未返回链接")
	}
	realCode := res.Data.Code
	if realCode == "" {
		realCode = code
	}
	return &ShareCreatedResult{URL: shareURL, Passcode: realCode}, nil
}
