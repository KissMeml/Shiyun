package parser

import (
	"context"
	"encoding/json"
	"io"
	"net/http"
	"strings"
	"testing"
)

func TestXunleiSmsReusesLoginDeviceAndReviewCreditKey(t *testing.T) {
	var sendsmsBody, smsloginBody map[string]any
	r := &Resolver{Client: &http.Client{Transport: roundTripFunc(func(req *http.Request) (*http.Response, error) {
		raw, _ := io.ReadAll(req.Body)
		switch {
		case strings.Contains(req.URL.Path, "/v3/sendsms"):
			_ = json.Unmarshal(raw, &sendsmsBody)
			return jsonResp(200, `{"creditkey":"sms-ck","token":"sms-tok"}`), nil
		case strings.Contains(req.URL.Path, "/v3/smslogin"):
			_ = json.Unmarshal(raw, &smsloginBody)
			return jsonResp(200, `{"sessionID":"sid1","nickName":"迅雷用户","userID":"uid1"}`), nil
		case strings.Contains(req.URL.Path, "captcha/init"):
			return jsonResp(200, `{"captcha_token":"cap1"}`), nil
		case strings.Contains(req.URL.Path, "signin/token"):
			return jsonResp(200, `{"access_token":"at1","refresh_token":"rt1"}`), nil
		default:
			return jsonResp(404, `{}`), nil
		}
	})}}

	ck, tok := ParseXunleiReviewParams("https://pan.xunlei.com/verify?creditkey=review-ck&token=review-tok")
	if ck != "review-ck" || tok != "review-tok" {
		t.Fatalf("ParseXunleiReviewParams = (%q,%q)", ck, tok)
	}
	ch, err := r.SendXunleiSmsCode(context.Background(), "13800138000", "dev-login-1", ck, tok)
	if err != nil {
		t.Fatalf("SendXunleiSmsCode: %v", err)
	}
	if sendsmsBody["devicesign"] != XunleiDeviceSign("dev-login-1") || sendsmsBody["creditkey"] != "review-ck" {
		t.Fatalf("sendsms did not reuse login device/review creditkey: %+v", sendsmsBody)
	}
	if ch.DeviceID != "dev-login-1" || ch.CreditKey != "sms-ck" {
		t.Fatalf("challenge = %+v", ch)
	}
	if _, _, err := r.LoginWithSms(context.Background(), ch, "123456"); err != nil {
		t.Fatalf("LoginWithSms: %v", err)
	}
	if smsloginBody["devicesign"] != XunleiDeviceSign("dev-login-1") || smsloginBody["creditkey"] != "sms-ck" {
		t.Fatalf("smslogin did not reuse device/creditkey: %+v", smsloginBody)
	}
}
