package parser

import (
	"context"
	"encoding/json"
	"fmt"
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
	ch, err := r.SendSmsCode(context.Background(), "xunlei", "13800138000")
	if err != nil {
		t.Fatalf("SendSmsCode: %v", err)
	}
	for _, key := range []string{"protocolVersion", "sequenceNo", "platformVersion", "appid", "clientVersion", "peerID", "appName", "sdkVersion", "devicesign", "netWorkType", "providerName", "deviceModel", "deviceName", "OSVersion", "hl"} {
		if sendsmsBody[key] == nil || strings.TrimSpace(fmt.Sprint(sendsmsBody[key])) == "" {
			t.Fatalf("sendsms body missing %s: %+v", key, sendsmsBody)
		}
	}
	if sendsmsBody["devicesign"] != XunleiDeviceSign(ch.DeviceID) || ch.CreditKey != "sms-ck" {
		t.Fatalf("sendsms challenge/body mismatch: ch=%+v body=%+v", ch, sendsmsBody)
	}
	if _, _, err := r.LoginWithSms(context.Background(), ch, "123456"); err != nil {
		t.Fatalf("LoginWithSms: %v", err)
	}
	if smsloginBody["devicesign"] != XunleiDeviceSign(ch.DeviceID) || smsloginBody["creditkey"] != "sms-ck" {
		t.Fatalf("smslogin did not reuse SMS challenge device/creditkey: %+v", smsloginBody)
	}
	for _, key := range []string{"protocolVersion", "sequenceNo", "appid", "peerID", "netWorkType", "hl"} {
		if smsloginBody[key] == nil {
			t.Fatalf("smslogin body missing %s: %+v", key, smsloginBody)
		}
	}
}
