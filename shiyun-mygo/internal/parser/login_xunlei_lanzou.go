package parser

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/http/cookiejar"
	"net/url"
	"strconv"
	"strings"
	"time"
)

const (
	lanzouWebUA      = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
	lanzouAccounts   = "https://accounts.woozooo.com/accounts.php"
	lanzouAccOrigin  = "https://accounts.woozooo.com"
	lanzouMydiskPage = "https://pc.woozooo.com/mydisk.php?item=files&action=index"
	xunleiLoginURL   = "https://xluser-ssl.xunlei.com/xluser.core.login/v3/login"
	xunleiSdkUA      = "android-ok-http-client/xl-acc-sdk/version-5.1.3.513006"
	xunleiSigninURL  = "https://xluser-ssl.xunlei.com/v1/auth/signin/token"
)

// LoginLanzouPassword 通过蓝奏云官网 accounts.php 完成账号密码登录，返回可持久化的 Cookie。
func (r *Resolver) LoginLanzouPassword(ctx context.Context, username, password string) (string, string, error) {
	name := strings.TrimSpace(username)
	if name == "" || password == "" {
		return "", "", fmt.Errorf("请输入蓝奏云账号和密码")
	}
	jar, _ := cookiejar.New(nil)
	client := &http.Client{Timeout: 20 * time.Second, Jar: jar}
	if r.Client != nil {
		client.Transport = r.Client.Transport
		if r.Client.Timeout > 0 {
			client.Timeout = r.Client.Timeout
		}
	}
	postLogin := func() (string, error) {
		form := url.Values{}
		form.Set("task", "uselogin")
		form.Set("username", name)
		form.Set("password", password)
		form.Set("ref", "pc.woozooo.com")
		req, err := http.NewRequestWithContext(ctx, http.MethodPost, lanzouAccounts, strings.NewReader(form.Encode()))
		if err != nil {
			return "", err
		}
		req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		req.Header.Set("User-Agent", lanzouWebUA)
		req.Header.Set("Origin", lanzouAccOrigin)
		req.Header.Set("Referer", lanzouAccOrigin+"/accounts.php?action=login&ref=pc.woozooo.com")
		req.Header.Set("X-Requested-With", "XMLHttpRequest")
		req.Header.Set("Accept", "application/json, text/javascript, */*; q=0.01")
		resp, err := client.Do(req)
		if err != nil {
			return "", err
		}
		defer resp.Body.Close()
		raw, _ := io.ReadAll(io.LimitReader(resp.Body, 2<<20))
		return string(raw), nil
	}
	body, err := postLogin()
	if err != nil {
		return "", "", err
	}
	accURL, _ := url.Parse(lanzouAccOrigin + "/")
	for attempt := 0; attempt < 4 && strings.Contains(body, "arg1=") && !strings.Contains(body, `"zt"`); attempt++ {
		m := reLanzouArg1.FindStringSubmatch(body)
		if len(m) < 2 {
			break
		}
		ch := LanzouAcwScV2(m[1])
		if ch == "" {
			break
		}
		jar.SetCookies(accURL, []*http.Cookie{{Name: "acw_sc__v2", Value: ch, Path: "/"}})
		body, err = postLogin()
		if err != nil {
			return "", "", err
		}
	}
	var res struct {
		ZT   any    `json:"zt"`
		Msgs string `json:"msgs"`
	}
	if err := json.Unmarshal([]byte(body), &res); err != nil {
		return "", "", fmt.Errorf("蓝奏云登录失败，请稍后重试")
	}
	if fmt.Sprint(res.ZT) != "1" {
		msg := strings.TrimSpace(res.Msgs)
		if msg == "" {
			msg = "蓝奏云登录失败，请检查账号密码"
		}
		return "", "", fmt.Errorf("%s", msg)
	}
	if msgs := strings.TrimSpace(res.Msgs); strings.HasPrefix(msgs, "http://") || strings.HasPrefix(msgs, "https://") {
		for _, target := range []string{msgs, lanzouMydiskPage} {
			req, reqErr := http.NewRequestWithContext(ctx, http.MethodGet, target, nil)
			if reqErr != nil {
				continue
			}
			req.Header.Set("User-Agent", lanzouWebUA)
			req.Header.Set("Referer", lanzouAccOrigin+"/")
			if resp, doErr := client.Do(req); doErr == nil {
				_, _ = io.Copy(io.Discard, io.LimitReader(resp.Body, 1<<20))
				resp.Body.Close()
			}
		}
	}
	pcURL, _ := url.Parse("https://pc.woozooo.com/")
	cookies := jar.Cookies(pcURL)
	var parts []string
	hasYlogin, hasPhp := false, false
	for _, ck := range cookies {
		if ck.Name == "" || ck.Value == "" {
			continue
		}
		if ck.Name == "ylogin" {
			hasYlogin = true
		}
		if ck.Name == "phpdisk_info" {
			hasPhp = true
		}
		parts = append(parts, ck.Name+"="+ck.Value)
	}
	cookie := strings.Join(parts, "; ")
	if !hasYlogin || !hasPhp {
		return "", "", fmt.Errorf("蓝奏云登录未获取到有效凭据，请重试")
	}
	return cookie, name, nil
}

// XunleiLoginResult 迅雷账号密码登录结果；NeedSms=true 表示触发安全验证，需要走短信验证码流程。
type XunleiLoginResult struct {
	NeedSms   bool   `json:"needSms"`
	Security  string `json:"security"`
	Nickname  string `json:"nickname"`
	Message   string `json:"message"`
	ReviewURL string `json:"reviewUrl"`
	DeviceID  string `json:"deviceId"`
}

func jsonText(m map[string]any, keys ...string) string {
	for _, k := range keys {
		if v, ok := m[k]; ok && v != nil {
			s := strings.TrimSpace(fmt.Sprint(v))
			if s != "" && s != "<nil>" {
				return s
			}
		}
	}
	return ""
}

// LoginXunleiPassword 复刻官方客户端 v3/login：密码登录成功则换取 access_token；触发 review_panel 时返回 NeedSms。
func (r *Resolver) LoginXunleiPassword(ctx context.Context, username, password string) (*XunleiLoginResult, error) {
	u := strings.TrimSpace(username)
	if u == "" || password == "" {
		return nil, fmt.Errorf("请输入迅雷账号和密码")
	}
	deviceID := randomHex32()
	peerID := randomHex32()
	seq := fmt.Sprintf("%d", 10000000+time.Now().UnixNano()%90000000)
	body, _ := json.Marshal(map[string]any{
		"protocolVersion": "301", "sequenceNo": seq, "platformVersion": "10",
		"isCompressed": "0", "appid": "40", "clientVersion": "25.0.5.25",
		"peerID": peerID, "appName": "ANDROID-com.xunlei.downloadprovider",
		"sdkVersion": "513006", "devicesign": XunleiDeviceSign(deviceID),
		"netWorkType": "WIFI", "providerName": "NONE", "deviceModel": "M2004J7AC",
		"deviceName": "Xiaomi_M2004j7ac", "OSVersion": "12", "creditkey": "", "hl": "zh-CN",
		"userName": u, "passWord": password, "verifyKey": "", "verifyCode": "", "isMd5Pwd": "0",
	})
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, xunleiLoginURL, bytes.NewReader(body))
	if err != nil {
		return nil, err
	}
	req.Header.Set("Content-Type", "application/json; charset=utf-8")
	req.Header.Set("User-Agent", xunleiSdkUA)
	cl := r.Client
	if cl == nil {
		cl = http.DefaultClient
	}
	resp, err := cl.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	raw, _ := io.ReadAll(io.LimitReader(resp.Body, 2<<20))
	var m map[string]any
	if err := json.Unmarshal(raw, &m); err != nil {
		return nil, fmt.Errorf("迅雷登录响应解析失败")
	}
	errorCode := jsonText(m, "errorCode")
	errName := jsonText(m, "error")
	if errorCode == "0" || errName == "success" {
		sessionID := jsonText(m, "sessionID")
		if sessionID == "" {
			return nil, fmt.Errorf("迅雷登录未返回会话")
		}
		return r.finishXunleiLogin(ctx, deviceID, u, sessionID, jsonText(m, "userID"), jsonText(m, "nickName"))
	}
	needSms := errName == "review_panel" || errorCode == "1007" || jsonText(m, "verifyType") != ""
	msg := jsonText(m, "errorDesc", "error_description")
	if msg == "" {
		msg = "迅雷登录失败，请检查账号密码"
	}
	if needSms {
		// review_panel 的 errorDesc 常为“拉取验证页面[1007]”，对用户没有意义，统一给可操作提示。
		msg = "已触发安全验证，请使用短信验证码登录"
		return &XunleiLoginResult{
			NeedSms: true, Message: msg, ReviewURL: jsonText(m, "reviewurl"), DeviceID: deviceID,
		}, nil
	}
	return nil, fmt.Errorf("%s", msg)
}

// ParseXunleiReviewParams 解析 review_panel 返回的 reviewurl 里的 creditkey / token。
func ParseXunleiReviewParams(raw string) (creditKey, token string) {
	u, err := url.Parse(strings.TrimSpace(raw))
	if err != nil {
		return "", ""
	}
	q := u.Query()
	return strings.TrimSpace(q.Get("creditkey")), strings.TrimSpace(q.Get("token"))
}

func (r *Resolver) initXunleiCaptchaForSignin(ctx context.Context, deviceID, username, userID, action string) string {
	ts := strconv.FormatInt(time.Now().UnixMilli(), 10)
	payload, _ := json.Marshal(map[string]any{
		"action": action, "captcha_token": "", "client_id": xunleiAppClientID, "device_id": deviceID,
		"meta": map[string]any{
			"username":       username,
			"client_version": "8.31.0.9726",
			"package_name":   "com.xunlei.downloadprovider",
			"timestamp":      ts,
			"captcha_sign":   XunleiCaptchaSign(deviceID, ts),
			"user_id":        userID,
		},
		"redirect_uri": "xlaccsdk01://xunlei.com/callback?state=harbor",
	})
	req, _ := http.NewRequestWithContext(ctx, http.MethodPost, "https://xluser-ssl.xunlei.com/v1/shield/captcha/init", bytes.NewReader(payload))
	req.Header.Set("Content-Type", "application/json; charset=utf-8")
	req.Header.Set("User-Agent", xunleiAppUA)
	req.Header.Set("Accept", "application/json;charset=UTF-8")
	req.Header.Set("X-Client-Id", xunleiAppClientID)
	req.Header.Set("X-Device-Id", deviceID)
	req.Header.Set("X-Client-Version", "8.31.0.9726")
	cl := r.Client
	if cl == nil {
		cl = http.DefaultClient
	}
	resp, err := cl.Do(req)
	if err != nil {
		return ""
	}
	defer resp.Body.Close()
	var out struct {
		CaptchaToken string `json:"captcha_token"`
	}
	_ = json.NewDecoder(io.LimitReader(resp.Body, 1<<20)).Decode(&out)
	return out.CaptchaToken
}

func (r *Resolver) finishXunleiLogin(ctx context.Context, deviceID, username, sessionID, userID, nickname string) (*XunleiLoginResult, error) {
	capTok := r.initXunleiCaptchaForSignin(ctx, deviceID, username, userID, "POST:/auth/signin/token")
	exBody, _ := json.Marshal(map[string]any{
		"client_id":     xunleiAppClientID,
		"client_secret": "Xp6vsy4tN9toTVdMSpomVdXpRmES",
		"provider":      "access_end_point_token",
		"signin_token":  sessionID,
	})
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, xunleiSigninURL, bytes.NewReader(exBody))
	if err != nil {
		return nil, err
	}
	req.Header.Set("Content-Type", "application/json; charset=utf-8")
	req.Header.Set("Accept", "application/json;charset=UTF-8")
	req.Header.Set("User-Agent", xunleiAppUA)
	req.Header.Set("X-Client-Id", xunleiAppClientID)
	req.Header.Set("X-Device-Id", deviceID)
	req.Header.Set("X-Client-Version", "8.31.0.9726")
	if capTok != "" {
		req.Header.Set("X-Captcha-Token", capTok)
	}
	cl := r.Client
	if cl == nil {
		cl = http.DefaultClient
	}
	resp, err := cl.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	var out struct {
		AccessToken  string `json:"access_token"`
		RefreshToken string `json:"refresh_token"`
	}
	_ = json.NewDecoder(io.LimitReader(resp.Body, 1<<20)).Decode(&out)
	if out.AccessToken == "" {
		return nil, fmt.Errorf("迅雷换取访问令牌失败")
	}
	cred, _ := json.Marshal(map[string]any{
		"access_token":  out.AccessToken,
		"refresh_token": out.RefreshToken,
		"device_id":     deviceID,
		"client_id":     xunleiAppClientID,
	})
	nick := strings.TrimSpace(nickname)
	if nick == "" {
		nick = "迅雷用户"
	}
	return &XunleiLoginResult{Security: string(cred), Nickname: nick, DeviceID: deviceID}, nil
}
