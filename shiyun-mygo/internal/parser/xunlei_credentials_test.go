package parser

import (
	"context"
	"net/http"
	"strings"
	"testing"
)

func TestParseXunleiCredRejectsLegacyCookie(t *testing.T) {
	legacy := "deviceid=abc123; sessionid=xyz789; userid=42"
	c := parseXunleiCred(legacy)
	if !c.LegacyCookie || c.AccessToken != "" {
		t.Fatalf("legacy cookie must not become bearer token: %+v", c)
	}
	valid := parseXunleiCred(`{"access_token":"real_xl_access_tok","refresh_token":"rt_123","client_id":"Xqp0kJBXWhwaTpB6","device_id":"dev1"}`)
	if valid.LegacyCookie || valid.AccessToken != "real_xl_access_tok" || !valid.IsWeb {
		t.Fatalf("valid web credential parsed incorrectly: %+v", valid)
	}
}

func TestListDriveDirXunleiLegacyCookieAsksRelogin(t *testing.T) {
	called := false
	r := &Resolver{Client: &http.Client{Transport: roundTripFunc(func(req *http.Request) (*http.Response, error) {
		called = true
		return jsonResp(500, `{}`), nil
	})}}
	_, err := r.ListDriveDir(context.Background(), "xunlei", "deviceid=abc; sessionid=xyz", "", "")
	if err == nil || !strings.Contains(err.Error(), "重新登录") {
		t.Fatalf("expected relogin error, got %v", err)
	}
	if called {
		t.Fatal("legacy cookie must not reach Xunlei API")
	}
}

func TestListDriveDirXunleiSurfacesAPIErrorAndParsesFolders(t *testing.T) {
	cred := `{"access_token":"real_xl_access_tok","client_id":"Xqp0kJBXWhwaTpB6","device_id":"dev1","captcha_token":"cap1"}`
	query := ""
	r := &Resolver{Client: &http.Client{Transport: roundTripFunc(func(req *http.Request) (*http.Response, error) {
		if strings.Contains(req.URL.Path, "/captcha/init") {
			return jsonResp(200, `{"captcha_token":"action_cap"}`), nil
		}
		query = req.URL.RawQuery
		if req.Header.Get("Authorization") != "Bearer real_xl_access_tok" {
			t.Fatalf("unexpected Authorization %q", req.Header.Get("Authorization"))
		}
		return jsonResp(200, `{"files":[{"id":"folder_1","name":"叮叮猫","size":"0","kind":"drive#folder"},{"id":"file_1","name":"a.bin","size":"12","kind":"drive#file"}]}`), nil
	})}}
	items, err := r.ListDriveDir(context.Background(), "xunlei", cred, "parent_1", "")
	if err != nil {
		t.Fatal(err)
	}
	if len(items) != 2 || !items[0].IsDir || items[1].IsDir || items[0].ParentID != "parent_1" {
		t.Fatalf("unexpected items: %+v", items)
	}
	if !strings.Contains(query, "with_audit=true") || !strings.Contains(query, "thumbnail_size=SIZE_SMALL") {
		t.Fatalf("missing Android parity query params: %s", query)
	}

	r2 := &Resolver{Client: &http.Client{Transport: roundTripFunc(func(req *http.Request) (*http.Response, error) {
		return jsonResp(401, `{"error":"unauthenticated","error_code":16,"error_description":"帐号认证失败，请重新登录"}`), nil
	})}}
	_, err = r2.ListDriveDir(context.Background(), "xunlei", cred, "", "")
	if err == nil || !strings.Contains(err.Error(), "重新登录") {
		t.Fatalf("expected surfaced auth error, got %v", err)
	}
}

func TestResolveXunleiShareIgnoresLegacyCookieBearer(t *testing.T) {
	authSeen := "unset"
	r := &Resolver{Client: &http.Client{Transport: roundTripFunc(func(req *http.Request) (*http.Response, error) {
		if strings.Contains(req.URL.Path, "/captcha/init") {
			return jsonResp(200, `{"captcha_token":"cap_public"}`), nil
		}
		if req.URL.Host == "api-pan.xunlei.com" && req.URL.Path == "/drive/v1/share" {
			authSeen = req.Header.Get("Authorization")
			return jsonResp(200, `{"share_status":"OK","title":"叮叮猫","pass_code_token":"ptok","files":[{"id":"folder_1","name":"叮叮猫","size":"0","kind":"drive#folder"}]}`), nil
		}
		return jsonResp(404, `{}`), nil
	})}}
	parsed := &ParsedLink{Kind: KindShare, Platform: "xunlei", ShareID: "VP9OAG7UMaOVAclDzMALjk6NA1", Password: "cidk"}
	items, note, err := r.resolveXunleiShare(context.Background(), parsed, "deviceid=abc; sessionid=xyz")
	if err != nil {
		t.Fatal(err)
	}
	if authSeen != "" {
		t.Fatalf("legacy cookie must not be sent as Bearer, got %q", authSeen)
	}
	if len(items) != 1 || !items[0].IsDir || !strings.Contains(note, "叮叮猫") {
		t.Fatalf("unexpected resolve result items=%+v note=%q", items, note)
	}
}

func TestResolveXunleiShareRetriesTransient502(t *testing.T) {
	hits := 0
	r := &Resolver{Client: &http.Client{Transport: roundTripFunc(func(req *http.Request) (*http.Response, error) {
		if strings.Contains(req.URL.Path, "/captcha/init") {
			return jsonResp(200, `{"captcha_token":"cap_public"}`), nil
		}
		if req.URL.Host == "api-pan.xunlei.com" && req.URL.Path == "/drive/v1/share" {
			hits++
			if hits == 1 {
				return jsonResp(502, `bad gateway`), nil
			}
			return jsonResp(200, `{"share_status":"OK","title":"叮叮猫","pass_code_token":"ptok","files":[]}`), nil
		}
		return jsonResp(404, `{}`), nil
	})}}
	parsed := &ParsedLink{Kind: KindShare, Platform: "xunlei", ShareID: "VP9OAG7UMaOVAclDzMALjk6NA1", Password: "cidk"}
	if _, _, err := r.resolveXunleiShare(context.Background(), parsed, ""); err != nil {
		t.Fatalf("expected retry to succeed, got %v", err)
	}
	if hits != 2 {
		t.Fatalf("expected 2 share attempts, got %d", hits)
	}
}

func TestListXunleiShareDirUsesAnonymousFallbackForLegacyCookie(t *testing.T) {
	authSeen := "unset"
	r := &Resolver{Client: &http.Client{Transport: roundTripFunc(func(req *http.Request) (*http.Response, error) {
		if strings.Contains(req.URL.Path, "/captcha/init") {
			return jsonResp(200, `{"captcha_token":"cap_public"}`), nil
		}
		if req.URL.Host == "api-pan.xunlei.com" && req.URL.Path == "/drive/v1/share/detail" {
			authSeen = req.Header.Get("Authorization")
			return jsonResp(200, `{"files":[{"id":"sub_1","name":"子目录","size":"0","kind":"drive#folder"}]}`), nil
		}
		return jsonResp(404, `{}`), nil
	})}}
	items, err := r.listXunleiShareDir(context.Background(), ResolvedItem{
		ID: "folder_1", IsDir: true, Platform: "xunlei", ShareID: "VP9OAG7UMaOVAclDzMALjk6NA1", ShareToken: "ptok",
	}, "deviceid=abc; sessionid=xyz")
	if err != nil {
		t.Fatal(err)
	}
	if authSeen != "" {
		t.Fatalf("legacy cookie must not be sent as Bearer, got %q", authSeen)
	}
	if len(items) != 1 || !items[0].IsDir || items[0].ParentID != "folder_1" {
		t.Fatalf("unexpected subdir items: %+v", items)
	}
}

func TestParseXunleiCredAllowsOpaqueTokenWithPadding(t *testing.T) {
	c := parseXunleiCred("abcdefghijklmnopqrstuv==")
	if c.LegacyCookie || c.AccessToken != "abcdefghijklmnopqrstuv==" {
		t.Fatalf("opaque token must not be mistaken for legacy cookie: %+v", c)
	}
}

func TestResolveXunleiShareFallsBackAnonymousOn401(t *testing.T) {
	shareHits := 0
	authSeen := []string{}
	r := &Resolver{Client: &http.Client{Transport: roundTripFunc(func(req *http.Request) (*http.Response, error) {
		if strings.Contains(req.URL.Path, "/captcha/init") {
			return jsonResp(200, `{"captcha_token":"cap_public"}`), nil
		}
		if req.URL.Host == "api-pan.xunlei.com" && req.URL.Path == "/drive/v1/share" {
			shareHits++
			authSeen = append(authSeen, req.Header.Get("Authorization"))
			if shareHits == 1 {
				return jsonResp(401, `{"error":"unauthenticated","error_code":16}`), nil
			}
			return jsonResp(200, `{"share_status":"OK","title":"叮叮猫","pass_code_token":"ptok","files":[{"id":"d1","name":"叮叮猫","size":"0","kind":"drive#folder"}]}`), nil
		}
		return jsonResp(404, `{}`), nil
	})}}
	parsed := &ParsedLink{Kind: KindShare, Platform: "xunlei", ShareID: "VP9OAG7UMaOVAclDzMALjk6NA1", Password: "cidk"}
	items, _, err := r.resolveXunleiShare(context.Background(), parsed, `{"access_token":"expired_token_12345","client_id":"Xqp0kJBXWhwaTpB6","device_id":"dev1"}`)
	if err != nil {
		t.Fatal(err)
	}
	if len(items) != 1 || !items[0].IsDir {
		t.Fatalf("unexpected items: %+v", items)
	}
	if shareHits != 2 || authSeen[0] != "Bearer expired_token_12345" || authSeen[1] != "" {
		t.Fatalf("expected authenticated then anonymous attempt, hits=%d auth=%v", shareHits, authSeen)
	}
}

func TestListDriveDirXunleiRetriesCaptchaInvalidWithFreshActionToken(t *testing.T) {
	capInits := 0
	fileCalls := 0
	r := &Resolver{Client: &http.Client{Transport: roundTripFunc(func(req *http.Request) (*http.Response, error) {
		if strings.Contains(req.URL.Path, "/captcha/init") {
			capInits++
			tok := "stale_saved_cap"
			if capInits >= 2 {
				tok = "fresh_action_cap"
			}
			return jsonResp(200, `{"captcha_token":"`+tok+`"}`), nil
		}
		if req.URL.Host == "api-pan.xunlei.com" && req.URL.Path == "/drive/v1/files" {
			fileCalls++
			if req.Header.Get("X-Captcha-Token") != "fresh_action_cap" {
				return jsonResp(400, `{"error":"captcha_invalid","error_description":"captcha invalid"}`), nil
			}
			if !strings.Contains(req.URL.RawQuery, "action-independent=1") && !strings.Contains(req.URL.RawQuery, "parent_id=") {
				return jsonResp(400, `{"error":"bad_request"}`), nil
			}
			return jsonResp(200, `{"files":[{"id":"folder_1","name":"叮叮猫","size":"0","kind":"drive#folder"}]}`), nil
		}
		return jsonResp(404, `{}`), nil
	})}}
	cred := `{"access_token":"real_xl_access_tok","client_id":"Xqp0kJBXWhwaTpB6","device_id":"dev1","captcha_token":"stale_saved_cap"}`
	items, err := r.ListDriveDir(context.Background(), "xunlei", cred, "", "")
	if err != nil {
		t.Fatal(err)
	}
	if len(items) != 1 || !items[0].IsDir {
		t.Fatalf("unexpected items: %+v", items)
	}
	if capInits != 2 || fileCalls != 2 {
		t.Fatalf("expected captcha init per action plus retry, capInits=%d fileCalls=%d", capInits, fileCalls)
	}
}

func TestXunleiShareTextLinesAreNotMisdetectedAsKouling(t *testing.T) {
	for _, line := range []string{
		"提取码: cidk",
		"复制这段内容后打开手机迅雷App，查看更方便",
	} {
		if p := Detect(line); p != nil {
			t.Fatalf("line %q must not be detected as a command: %+v", line, p)
		}
		if LooksLikeStarSeaCommand(line) {
			t.Fatalf("line %q must not be sent to StarSea kouling API", line)
		}
	}
}

func TestXunleiShareTextSplitsAsSingleResolve(t *testing.T) {
	text := "分享文件: 叮叮猫\n链接: https://pan.xunlei.com/s/VP9OAG7UMaOVAclDzMALjk6NA1\n提取码: cidk\n复制这段内容后打开手机迅雷App，查看更方便"
	all := DetectAll(text)
	if len(all) != 1 || all[0].Platform != "xunlei" || all[0].Password != "cidk" {
		t.Fatalf("expected single xunlei share with pwd, got %+v", all)
	}
}
