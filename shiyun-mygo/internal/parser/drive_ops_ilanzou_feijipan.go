package parser

import (
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"
)

// 蓝奏优享 / 小飞机网盘个人目录浏览与下载（对齐 Android FeijipanApi / ILanzouApi）。

func jsonAnyString(v any) string {
	switch t := v.(type) {
	case string:
		return t
	case json.Number:
		return t.String()
	case float64:
		return strconv.FormatInt(int64(t), 10)
	case bool:
		if t {
			return "1"
		}
		return "0"
	case nil:
		return ""
	default:
		return fmt.Sprint(t)
	}
}

func jsonAnyInt(v any) int {
	switch t := v.(type) {
	case json.Number:
		n, _ := t.Int64()
		return int(n)
	case float64:
		return int(t)
	case string:
		n, _ := strconv.Atoi(strings.TrimSpace(t))
		return n
	default:
		return 0
	}
}

func feijipanUserIdFromCookie(cookie string) string {
	trimmed := strings.TrimSpace(strings.TrimPrefix(strings.TrimSpace(cookie), "Bearer "))
	var m map[string]any
	if json.Unmarshal([]byte(trimmed), &m) != nil {
		return ""
	}
	for _, k := range []string{"userId", "user_id", "uid"} {
		if v := strings.TrimSpace(jsonAnyString(m[k])); v != "" {
			return v
		}
	}
	return ""
}

func (r *Resolver) fetchFeijipanUserId(ctx context.Context, token, uuid string) string {
	u := r.feijipanURL("/app/user/account/map", uuid, nil, token, time.Now().UnixMilli())
	req, _ := http.NewRequestWithContext(ctx, http.MethodGet, u, nil)
	req.Header.Set("User-Agent", uaChromeDesktop)
	req.Header.Set("Origin", "https://www.feijipan.com")
	req.Header.Set("Referer", "https://www.feijipan.com/")
	resp, err := r.Client.Do(req)
	if err != nil {
		return ""
	}
	defer resp.Body.Close()
	var res struct {
		Map  map[string]any `json:"map"`
		Data map[string]any `json:"data"`
	}
	dec := json.NewDecoder(io.LimitReader(resp.Body, 1<<20))
	dec.UseNumber()
	if dec.Decode(&res) != nil {
		return ""
	}
	for _, m := range []map[string]any{res.Map, res.Data} {
		if m == nil {
			continue
		}
		for _, k := range []string{"userId", "user_id", "uid"} {
			if v := strings.TrimSpace(jsonAnyString(m[k])); v != "" {
				return v
			}
		}
	}
	return ""
}

func (r *Resolver) listFeijipanDriveDir(ctx context.Context, cookie, parentID, keyword string) ([]ResolvedItem, error) {
	token, uuid := parseFeijipanVerifyCred(cookie)
	if strings.TrimSpace(token) == "" {
		return nil, fmt.Errorf("请先登录小飞机网盘")
	}
	userId := feijipanUserIdFromCookie(cookie)
	if userId == "" {
		userId = r.fetchFeijipanUserId(ctx, token, uuid)
	}
	folder := strings.TrimPrefix(strings.TrimSpace(parentID), "d:")
	if folder == "" || folder == "root" {
		folder = "0"
	}
	kw := strings.ToLower(strings.TrimSpace(keyword))
	var items []ResolvedItem
	for page := 1; page <= 1000; page++ {
		u := r.feijipanURL("/app/record/file/list", uuid, map[string]string{
			"offset":   strconv.Itoa(page),
			"limit":    "60",
			"folderId": folder,
			"type":     "0",
		}, token, time.Now().UnixMilli())
		req, _ := http.NewRequestWithContext(ctx, http.MethodGet, u, nil)
		req.Header.Set("User-Agent", uaChromeDesktop)
		req.Header.Set("Origin", "https://www.feijipan.com")
		req.Header.Set("Referer", "https://www.feijipan.com/")
		resp, err := r.Client.Do(req)
		if err != nil {
			return nil, err
		}
		var lr struct {
			Code int    `json:"code"`
			Msg  string `json:"msg"`
			List []struct {
				FileType   any `json:"fileType"`
				FileID     any `json:"fileId"`
				FolderID   any `json:"folderId"`
				FileName   any `json:"fileName"`
				FolderName any `json:"folderName"`
				FileSize   any `json:"fileSize"`
			} `json:"list"`
			TotalPage any `json:"totalPage"`
		}
		decErr := func() error {
			defer resp.Body.Close()
			dec := json.NewDecoder(io.LimitReader(resp.Body, 4<<20))
			dec.UseNumber()
			return dec.Decode(&lr)
		}()
		if decErr != nil {
			return nil, decErr
		}
		if lr.Code != 200 {
			if lr.Code == -2 || resp.StatusCode == http.StatusUnauthorized {
				return nil, fmt.Errorf("小飞机登录已过期，请重新登录")
			}
			return nil, fmt.Errorf("小飞机目录加载失败（code=%d %s）", lr.Code, lr.Msg)
		}
		added := 0
		for _, row := range lr.List {
			isDir := jsonAnyInt(row.FileType) == 2
			id := "f:" + jsonAnyString(row.FileID)
			name := jsonAnyString(row.FileName)
			var sz int64
			if isDir {
				id = "d:" + jsonAnyString(row.FolderID)
				name = jsonAnyString(row.FolderName)
			} else if kb, err := strconv.ParseFloat(jsonAnyString(row.FileSize), 64); err == nil {
				sz = int64(kb * 1024)
			}
			if strings.TrimSpace(name) == "" {
				continue
			}
			if kw != "" && !strings.Contains(strings.ToLower(name), kw) {
				continue
			}
			added++
			items = append(items, ResolvedItem{
				ID:         id,
				Name:       name,
				Size:       sz,
				IsDir:      isDir,
				Platform:   "feijipan",
				ParentID:   parentID,
				ShareToken: uuid + "|" + userId,
			})
		}
		totalPage := jsonAnyInt(lr.TotalPage)
		if totalPage > 0 {
			if page >= totalPage {
				break
			}
		} else if len(lr.List) < 60 {
			break
		}
		if added == 0 && kw == "" {
			return nil, fmt.Errorf("小飞机文件分页异常，请重新打开目录")
		}
	}
	return items, nil
}

func ilanzouUserIdFromCookie(cookie string) string {
	trimmed := strings.TrimSpace(strings.TrimPrefix(strings.TrimSpace(cookie), "Bearer "))
	var m map[string]any
	if json.Unmarshal([]byte(trimmed), &m) != nil {
		return ""
	}
	for _, k := range []string{"userId", "user_id", "uid"} {
		if v := strings.TrimSpace(jsonAnyString(m[k])); v != "" {
			return v
		}
	}
	return ""
}

func (r *Resolver) fetchILanzouUserId(ctx context.Context, appToken, uuid string) string {
	ts, _ := ILanzouEncrypt(strconv.FormatInt(time.Now().UnixMilli(), 10))
	encToken := strings.ReplaceAll(url.QueryEscape(appToken), "%3A", ":")
	u := fmt.Sprintf("https://apis.ilanzou.com/proved/user/account/map?uuid=%s&devType=6&devCode=%s&devModel=chrome&devVersion=125&appVersion=&timestamp=%s&appToken=%s&extra=2",
		url.QueryEscape(uuid), url.QueryEscape(uuid), url.QueryEscape(ts), encToken)
	req, _ := http.NewRequestWithContext(ctx, http.MethodGet, u, nil)
	req.Header.Set("User-Agent", uaChromeDesktop)
	req.Header.Set("Origin", "https://www.ilanzou.com")
	req.Header.Set("Referer", "https://www.ilanzou.com/")
	req.Header.Set("Accept", "application/json, text/plain, */*")
	resp, err := r.Client.Do(req)
	if err != nil {
		return ""
	}
	defer resp.Body.Close()
	var res struct {
		Map  map[string]any `json:"map"`
		Data map[string]any `json:"data"`
	}
	dec := json.NewDecoder(io.LimitReader(resp.Body, 1<<20))
	dec.UseNumber()
	if dec.Decode(&res) != nil {
		return ""
	}
	for _, m := range []map[string]any{res.Map, res.Data} {
		if m == nil {
			continue
		}
		for _, k := range []string{"userId", "user_id", "uid"} {
			if v := strings.TrimSpace(jsonAnyString(m[k])); v != "" {
				return v
			}
		}
	}
	return ""
}

func (r *Resolver) listILanzouDriveDir(ctx context.Context, cookie, parentID, keyword string) ([]ResolvedItem, error) {
	appToken, uuid := parseILanzouVerifyCred(cookie)
	if strings.TrimSpace(appToken) == "" {
		return nil, fmt.Errorf("请先登录蓝奏优享")
	}
	userId := ilanzouUserIdFromCookie(cookie)
	if userId == "" {
		userId = r.fetchILanzouUserId(ctx, appToken, uuid)
	}
	folder := strings.TrimPrefix(strings.TrimSpace(parentID), "d:")
	if folder == "" {
		folder = "0"
	}
	kw := strings.ToLower(strings.TrimSpace(keyword))
	encToken := strings.ReplaceAll(url.QueryEscape(appToken), "%3A", ":")
	var items []ResolvedItem
	for page := 1; page <= 1000; page++ {
		ts, _ := ILanzouEncrypt(strconv.FormatInt(time.Now().UnixMilli(), 10))
		u := fmt.Sprintf("https://apis.ilanzou.com/proved/record/file/list?uuid=%s&devType=6&devCode=%s&devModel=chrome&devVersion=125&appVersion=&timestamp=%s&appToken=%s&extra=2&offset=%d&limit=60&folderId=%s&type=0",
			url.QueryEscape(uuid), url.QueryEscape(uuid), url.QueryEscape(ts), encToken, page, url.QueryEscape(folder))
		req, _ := http.NewRequestWithContext(ctx, http.MethodGet, u, nil)
		req.Header.Set("User-Agent", uaChromeDesktop)
		req.Header.Set("Origin", "https://www.ilanzou.com")
		req.Header.Set("Referer", "https://www.ilanzou.com/")
		req.Header.Set("Accept", "application/json, text/plain, */*")
		resp, err := r.Client.Do(req)
		if err != nil {
			return nil, err
		}
		var lr struct {
			Code int    `json:"code"`
			Msg  string `json:"msg"`
			List []struct {
				FileType   any `json:"fileType"`
				FileID     any `json:"fileId"`
				FolderID   any `json:"folderId"`
				FileName   any `json:"fileName"`
				FolderName any `json:"folderName"`
				FileSize   any `json:"fileSize"`
			} `json:"list"`
			TotalPage any `json:"totalPage"`
		}
		decErr := func() error {
			defer resp.Body.Close()
			dec := json.NewDecoder(io.LimitReader(resp.Body, 4<<20))
			dec.UseNumber()
			return dec.Decode(&lr)
		}()
		if decErr != nil {
			return nil, decErr
		}
		if lr.Code != 200 {
			if lr.Code == 401 || resp.StatusCode == http.StatusUnauthorized {
				return nil, fmt.Errorf("蓝奏优享登录已过期，请重新登录")
			}
			return nil, fmt.Errorf("蓝奏优享目录加载失败（%d）：%s", lr.Code, lr.Msg)
		}
		if len(lr.List) == 0 {
			break
		}
		added := 0
		for _, row := range lr.List {
			isDir := jsonAnyInt(row.FileType) == 2
			id := "f:" + jsonAnyString(row.FileID)
			name := jsonAnyString(row.FileName)
			var sz int64
			if isDir {
				id = "d:" + jsonAnyString(row.FolderID)
				name = jsonAnyString(row.FolderName)
			} else if kb, err := strconv.ParseFloat(jsonAnyString(row.FileSize), 64); err == nil {
				sz = int64(kb * 1024)
			}
			if strings.TrimSpace(name) == "" {
				continue
			}
			if kw != "" && !strings.Contains(strings.ToLower(name), kw) {
				continue
			}
			added++
			items = append(items, ResolvedItem{
				ID:         id,
				Name:       name,
				Size:       sz,
				IsDir:      isDir,
				Platform:   "ilanzou",
				ParentID:   parentID,
				ShareToken: userId,
			})
		}
		totalPage := jsonAnyInt(lr.TotalPage)
		if totalPage > 0 {
			if page >= totalPage {
				break
			}
		} else if len(lr.List) < 60 {
			break
		}
		if added == 0 && kw == "" {
			return nil, fmt.Errorf("蓝奏优享分页重复或不完整，请重新打开目录")
		}
	}
	return items, nil
}

func (r *Resolver) resolveFeijipanPersonalDownload(ctx context.Context, cookie string, item ResolvedItem) (string, map[string]string, error) {
	token, uuid := parseFeijipanVerifyCred(cookie)
	if strings.TrimSpace(token) == "" {
		return "", nil, fmt.Errorf("请先登录小飞机网盘")
	}
	userId := ""
	if parts := strings.SplitN(item.ShareToken, "|", 2); len(parts) > 0 {
		if strings.TrimSpace(parts[0]) != "" {
			uuid = strings.TrimSpace(parts[0])
		}
		if len(parts) > 1 {
			userId = strings.TrimSpace(parts[1])
		}
	}
	if userId == "" {
		userId = feijipanUserIdFromCookie(cookie)
	}
	if userId == "" {
		userId = r.fetchFeijipanUserId(ctx, token, uuid)
	}
	if userId == "" {
		return "", nil, fmt.Errorf("小飞机网盘缺少账号身份（userId），请重新登录")
	}
	rawID := strings.TrimPrefix(strings.TrimPrefix(item.ID, "f:"), "d:")
	stamp := time.Now().UnixMilli()
	dlID, _ := FeijipanEncrypt(rawID + "|" + userId)
	auth, _ := FeijipanEncrypt(fmt.Sprintf("%s|%d", rawID, stamp))
	u := r.feijipanURL("/ws/file/redirect", uuid, map[string]string{
		"enable":     "1",
		"downloadId": dlID,
		"auth":       auth,
	}, token, stamp)
	req, _ := http.NewRequestWithContext(ctx, http.MethodGet, u, nil)
	req.Header.Set("User-Agent", uaChromeDesktop)
	req.Header.Set("Referer", "https://www.feijipan.com/")
	client := *r.Client
	client.CheckRedirect = func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }
	resp, err := client.Do(req)
	if err != nil {
		return "", nil, err
	}
	defer resp.Body.Close()
	location := strings.TrimSpace(resp.Header.Get("Location"))
	if location == "" {
		body, _ := io.ReadAll(io.LimitReader(resp.Body, 1<<20))
		var fr struct {
			URLObj  string `json:"url"`
			Code    int    `json:"code"`
			Message string `json:"msg"`
			Data    struct {
				URL string `json:"url"`
			} `json:"data"`
		}
		if json.Unmarshal(body, &fr) == nil {
			location = strings.TrimSpace(fr.URLObj)
			if location == "" {
				location = strings.TrimSpace(fr.Data.URL)
			}
			if location == "" && fr.Message != "" {
				return "", nil, fmt.Errorf("小飞机取链失败：%s", fr.Message)
			}
		}
	}
	if !strings.HasPrefix(location, "http://") && !strings.HasPrefix(location, "https://") {
		return "", nil, fmt.Errorf("小飞机未返回下载地址")
	}
	return location, map[string]string{"User-Agent": uaChromeDesktop, "Referer": "https://www.feijipan.com/"}, nil
}

func (r *Resolver) resolveILanzouPersonalDownload(ctx context.Context, cookie string, item ResolvedItem) (string, map[string]string, error) {
	appToken, uuid := parseILanzouVerifyCred(cookie)
	if strings.TrimSpace(appToken) == "" {
		return "", nil, fmt.Errorf("请先登录蓝奏优享")
	}
	userId := strings.TrimSpace(item.ShareToken)
	if userId == "" {
		userId = ilanzouUserIdFromCookie(cookie)
	}
	if userId == "" {
		userId = r.fetchILanzouUserId(ctx, appToken, uuid)
	}
	if userId == "" {
		return "", nil, fmt.Errorf("蓝奏优享缺少账号身份（userId），请重新登录")
	}
	rawID := strings.TrimPrefix(strings.TrimPrefix(item.ID, "f:"), "d:")
	now := time.Now().UnixMilli()
	dlID, _ := ILanzouEncrypt(rawID + "|" + userId)
	auth, _ := ILanzouEncrypt(fmt.Sprintf("%s|%d", rawID, now))
	ts, _ := ILanzouEncrypt(strconv.FormatInt(now, 10))
	encToken := strings.ReplaceAll(url.QueryEscape(appToken), "%3A", ":")
	u := fmt.Sprintf("https://apis.ilanzou.com/unproved/file/redirect?uuid=%s&devType=6&devCode=%s&devModel=chrome&devVersion=125&appVersion=&timestamp=%s&appToken=%s&enable=1&downloadId=%s&auth=%s",
		url.QueryEscape(uuid), url.QueryEscape(uuid), url.QueryEscape(ts), encToken, url.QueryEscape(dlID), url.QueryEscape(auth))
	req, _ := http.NewRequestWithContext(ctx, http.MethodGet, u, nil)
	req.Header.Set("User-Agent", uaChromeDesktop)
	req.Header.Set("Origin", "https://www.ilanzou.com")
	req.Header.Set("Referer", "https://www.ilanzou.com/")
	client := *r.Client
	client.CheckRedirect = func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }
	resp, err := client.Do(req)
	if err != nil {
		return "", nil, err
	}
	defer resp.Body.Close()
	location := strings.TrimSpace(resp.Header.Get("Location"))
	if location == "" {
		var lr struct {
			URL  string `json:"url"`
			Msg  string `json:"msg"`
			Data struct {
				URL string `json:"url"`
			} `json:"data"`
		}
		body, _ := io.ReadAll(io.LimitReader(resp.Body, 1<<20))
		if json.Unmarshal(body, &lr) == nil {
			location = strings.TrimSpace(lr.URL)
			if location == "" {
				location = strings.TrimSpace(lr.Data.URL)
			}
			if location == "" && lr.Msg != "" {
				return "", nil, fmt.Errorf("蓝奏优享取链失败：%s", lr.Msg)
			}
		}
	}
	if location == "" {
		return "", nil, fmt.Errorf("蓝奏优享未返回下载地址，请检查文件权限")
	}
	if !strings.HasPrefix(location, "http://") && !strings.HasPrefix(location, "https://") {
		if base, err := url.Parse("https://apis.ilanzou.com"); err == nil {
			if ref, err := base.Parse(location); err == nil {
				location = ref.String()
			}
		}
	}
	return location, map[string]string{"User-Agent": uaChromeDesktop, "Referer": "https://www.ilanzou.com/"}, nil
}
