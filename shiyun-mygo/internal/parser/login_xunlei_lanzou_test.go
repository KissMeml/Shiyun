package parser

import (
	"context"
	"io"
	"net/http"
	"strings"
	"testing"
)

func TestLoginLanzouPassword(t *testing.T) {
	arg1 := strings.Repeat("0123456789abcdef", 2) + "01234567"
	wantAcw := LanzouAcwScV2(arg1)
	postCount := 0
	r := &Resolver{
		Client: &http.Client{
			Transport: roundTripFunc(func(req *http.Request) (*http.Response, error) {
				cookie := req.Header.Get("Cookie")
				switch {
				case strings.Contains(req.URL.Path, "accounts.php"):
					postCount++
					if postCount == 1 {
						if strings.Contains(cookie, "acw_sc__v2=") {
							t.Fatalf("first login request should not carry acw cookie")
						}
						return &http.Response{
							StatusCode: 200,
							Header:     http.Header{"Content-Type": []string{"text/html"}},
							Body:       io.NopCloser(strings.NewReader("<script>var arg1='" + arg1 + "';</script>")),
						}, nil
					}
					if !strings.Contains(cookie, "acw_sc__v2="+wantAcw) {
						t.Fatalf("second login request missing acw cookie, got %q", cookie)
					}
					return jsonResp(200, `{"zt":"1","msgs":"https://pc.woozooo.com/msgs?x=1"}`), nil
				case strings.Contains(req.URL.Host, "pc.woozooo.com"):
					return &http.Response{
						StatusCode: 200,
						Header: http.Header{
							"Content-Type": []string{"text/html"},
							"Set-Cookie":   []string{"ylogin=12345; Path=/", "phpdisk_info=abc123; Path=/", "PHPSESSID=s1; Path=/"},
						},
						Body: io.NopCloser(strings.NewReader("ok")),
					}, nil
				default:
					return jsonResp(404, `{}`), nil
				}
			}),
		},
	}
	cookie, nick, err := r.LoginWithPassword(context.Background(), "lanzou", "user", "pass")
	if err != nil {
		t.Fatalf("LoginWithPassword(lanzou) failed: %v", err)
	}
	if nick != "user" || !strings.Contains(cookie, "ylogin=12345") || !strings.Contains(cookie, "phpdisk_info=abc123") {
		t.Fatalf("unexpected lanzou login result: cookie=%q nick=%q", cookie, nick)
	}
}

func TestLoginXunleiPassword(t *testing.T) {
	needSmsTransport := roundTripFunc(func(req *http.Request) (*http.Response, error) {
		if strings.Contains(req.URL.Path, "/v3/login") {
			return jsonResp(200, `{"error":"review_panel","errorCode":"1007","errorDesc":"需要安全验证","reviewurl":"https://pan.xunlei.com/verify?creditkey=ck1"}`), nil
		}
		return jsonResp(404, `{}`), nil
	})
	r1 := &Resolver{Client: &http.Client{Transport: needSmsTransport}}
	res1, err := r1.LoginXunleiPassword(context.Background(), "13800138000", "pw")
	if err != nil || res1 == nil || !res1.NeedSms || res1.DeviceID == "" || res1.Message == "" {
		t.Fatalf("xunlei needSms result unexpected: %+v err=%v", res1, err)
	}

	okTransport := roundTripFunc(func(req *http.Request) (*http.Response, error) {
		switch {
		case strings.Contains(req.URL.Path, "/v3/login"):
			return jsonResp(200, `{"errorCode":"0","error":"success","sessionID":"sid1","nickName":"迅雷用户","userID":"uid1"}`), nil
		case strings.Contains(req.URL.Path, "captcha/init"):
			return jsonResp(200, `{"captcha_token":"cap1"}`), nil
		case strings.Contains(req.URL.Path, "signin/token"):
			return jsonResp(200, `{"access_token":"xl_at_123","refresh_token":"xl_rt"}`), nil
		default:
			return jsonResp(404, `{}`), nil
		}
	})
	r2 := &Resolver{Client: &http.Client{Transport: okTransport}}
	res2, err := r2.LoginXunleiPassword(context.Background(), "13800138000", "pw")
	if err != nil || res2 == nil || res2.NeedSms || res2.Security == "" || res2.Nickname != "迅雷用户" {
		t.Fatalf("xunlei success result unexpected: %+v err=%v", res2, err)
	}
	cred := parseXunleiCred(res2.Security)
	if cred.AccessToken != "xl_at_123" || cred.RefreshToken != "xl_rt" {
		t.Fatalf("unexpected xunlei cred: %+v", cred)
	}
}
