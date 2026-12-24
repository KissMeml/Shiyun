package parser

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"strings"
	"time"
)

// =========================================================================
// 分享转存到个人网盘：UC / 百度 / 139 / 123（对齐 Android ResolveRepository 实现）
// =========================================================================

func (r *Resolver) saveUCShareToDrive(ctx context.Context, cookie string, item ResolvedItem, targetDirID string) error {
	cfg, ok := quarkUCPlatformConfig("uc")
	if !ok {
		return fmt.Errorf("UC 转存配置缺失")
	}
	toDir := strings.TrimSpace(targetDirID)
	if toDir == "" {
		toDir = "0"
	}
	parent := strings.TrimSpace(item.ParentID)
	if parent == "" {
		parent = "0"
	}
	taskID, err := r.saveQuarkUCShareFile(ctx, cfg.apiBase, cfg.pr, cfg.referer, cfg.apiUA, cookie, parent, item.ShareID, item.ShareToken, item.ID, item.FIDToken, toDir)
	if err != nil {
		return fmt.Errorf("UC 转存失败：%w", err)
	}
	if strings.TrimSpace(taskID) == "" {
		return nil
	}
	if _, err := r.pollQuarkUCTask(ctx, cfg.apiBase, cfg.pr, cfg.referer, cfg.apiUA, cookie, taskID); err != nil {
		return fmt.Errorf("等待 UC 转存完成失败：%w", err)
	}
	return nil
}

func (r *Resolver) saveBaiduShareToDrive(ctx context.Context, cookie string, item ResolvedItem, targetDirID string) error {
	bdstoken, err := r.getBaiduBdstoken(ctx, cookie)
	if err != nil {
		return err
	}
	fsID := strings.TrimSpace(item.FIDToken)
	if fsID == "" {
		fsID = strings.TrimSpace(item.ID)
	}
	if fsID == "" {
		return fmt.Errorf("百度分享项缺少文件标识")
	}
	if strings.TrimSpace(item.ShareID) == "" || strings.TrimSpace(item.UserID) == "" {
		return fmt.Errorf("百度分享项缺少 share_id / uk")
	}
	toDir := strings.TrimSpace(targetDirID)
	if toDir == "" {
		toDir = "/"
	}
	if !strings.HasPrefix(toDir, "/") {
		toDir = "/" + toDir
	}
	if _, _, err := r.transferBaiduShare(ctx, cookie, bdstoken, item.ShareID, item.UserID, item.ShareToken, fsID, toDir); err != nil {
		return err
	}
	return nil
}

func (r *Resolver) c139ShareEncryptedPost(ctx context.Context, urlStr, plain, cookie string) (map[string]any, error) {
	enc, err := C139EncryptBody(plain, c139ShareAESKey)
	if err != nil {
		return nil, err
	}
	req, _ := http.NewRequestWithContext(ctx, http.MethodPost, urlStr, strings.NewReader(enc))
	auth := extractC139Authorization(cookie)
	if strings.HasPrefix(auth, "Basic ") {
		req.Header.Set("Authorization", auth)
	}
	req.Header.Set("hcy-cool-flag", "1")
	req.Header.Set("x-deviceinfo", "||3|12.27.0|||||chrome 150.0.0.0|360X444|zh-cn|||")
	req.Header.Set("x-huawei-channelsrc", "10245500")
	req.Header.Set("x-mm-source", "0002")
	req.Header.Set("mcloud-sign", c139SignHeader(plain))
	req.Header.Set("Content-Type", "application/json;charset=UTF-8")
	req.Header.Set("User-Agent", uaMobileAndroid)
	req.Header.Set("Origin", "https://yun.139.com")
	req.Header.Set("Referer", "https://yun.139.com/")
	req.Header.Set("Accept", "application/json, text/plain, */*")
	resp, err := r.Client.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	raw, _ := io.ReadAll(io.LimitReader(resp.Body, 2<<20))
	text := strings.TrimSpace(string(raw))
	if !strings.HasPrefix(text, "{") {
		if dec, derr := C139DecryptBody(text, c139ShareAESKey); derr == nil {
			text = dec
		}
	}
	var out map[string]any
	if err := json.Unmarshal([]byte(text), &out); err != nil {
		return nil, fmt.Errorf("139 转存响应解析失败")
	}
	code := jsonAnyString(out["resultCode"])
	if code == "" {
		code = jsonAnyString(out["code"])
	}
	if code != "" && code != "0" {
		desc := jsonAnyString(out["desc"])
		if desc == "" {
			desc = "转存失败"
		}
		return nil, fmt.Errorf("%s（%s）", desc, code)
	}
	return out, nil
}

func (r *Resolver) saveC139ShareToDrive(ctx context.Context, cookie string, item ResolvedItem, targetDirID string) error {
	auth := extractC139Authorization(cookie)
	account := extractC139Account(cookie, auth)
	if strings.TrimSpace(account) == "" {
		return fmt.Errorf("139 登录态缺少账号信息，请重新登录")
	}
	if strings.TrimSpace(item.ShareID) == "" || strings.TrimSpace(item.ID) == "" {
		return fmt.Errorf("139 分享项缺少 linkID / coID")
	}
	toFolder := strings.TrimSpace(targetDirID)
	if toFolder == "" {
		toFolder = "/"
	}
	reqBody := map[string]any{
		"createOuterLinkBatchOprTaskReq": map[string]any{
			"msisdn":       account,
			"ownerAccount": "",
			"taskType":     1,
			"taskInfo": map[string]any{
				"contentInfoList": []string{"/" + item.ID},
				"catalogInfoList": []string{},
				"newCatalogID":    toFolder,
				"linkID":          item.ShareID,
				"newCatalogName":  "手机图片",
				"needPassword":    true,
			},
			"linkID":       item.ShareID,
			"needPassword": true,
		},
		"commonAccountInfo": map[string]any{"account": account, "accountType": 1},
	}
	plainBytes, _ := json.Marshal(reqBody)
	out, err := r.c139ShareEncryptedPost(ctx,
		"https://share-kd-njs.yun.139.com/yun-share/richlifeApp/devapp/IBatchOprTask/createOuterLinkBatchOprTask",
		string(plainBytes), cookie)
	if err != nil {
		return fmt.Errorf("139 创建转存任务失败：%w", err)
	}
	data, _ := out["data"].(map[string]any)
	taskID := strings.TrimSpace(jsonAnyString(data["taskID"]))
	if taskID == "" {
		taskID = strings.TrimSpace(jsonAnyString(data["taskId"]))
	}
	if taskID == "" {
		return fmt.Errorf("139 创建转存任务失败：未返回任务 ID")
	}
	for i := 0; i < 30; i++ {
		select {
		case <-ctx.Done():
			return ctx.Err()
		case <-time.After(800 * time.Millisecond):
		}
		queryBody, _ := json.Marshal(map[string]any{
			"queryBatchOprTaskDetailReq": map[string]any{
				"taskID": taskID,
				"msisdn": account,
				"commonAccountInfo": map[string]any{
					"account":     account,
					"accountType": 1,
				},
			},
		})
		qout, err := r.c139ShareEncryptedPost(ctx,
			"https://share-kd-njs.yun.139.com/yun-share/richlifeApp/devapp/IBatchOprTask/queryBatchOprTaskDetail",
			string(queryBody), cookie)
		if err != nil {
			return fmt.Errorf("查询 139 转存结果失败：%w", err)
		}
		qdata, _ := qout["data"].(map[string]any)
		if qdata == nil {
			continue
		}
		if content, ok := qdata["contentList"].(map[string]any); ok {
			if arr, ok := content["idRspInfo"].([]any); ok {
				for _, raw := range arr {
					row, ok := raw.(map[string]any)
					if !ok {
						continue
					}
					reason := strings.TrimSpace(jsonAnyString(row["reason"]))
					if reason != "" && reason != "0000" {
						return fmt.Errorf("139 转存失败（%s）", reason)
					}
				}
			}
		}
		task, _ := qdata["batchOprTask"].(map[string]any)
		if task == nil {
			continue
		}
		progress := jsonAnyInt(task["progress"])
		status := jsonAnyInt(task["taskStatus"])
		if progress >= 100 && status == 2 {
			return nil
		}
	}
	return fmt.Errorf("139 转存超时或失败")
}

func (r *Resolver) savePan123ShareToDrive(ctx context.Context, token string, item ResolvedItem, targetDirID string) error {
	token = strings.TrimSpace(strings.TrimPrefix(strings.TrimSpace(token), "Bearer "))
	if token == "" {
		return fmt.Errorf("请先登录 123 云盘")
	}
	if strings.TrimSpace(item.ShareID) == "" {
		return fmt.Errorf("123 分享项缺少 shareKey")
	}
	parts := strings.SplitN(item.FIDToken, "|", 3)
	s3KeyFlag := strings.TrimSpace(parts[0])
	etag := ""
	storageNode := ""
	if len(parts) > 1 {
		etag = strings.TrimSpace(parts[1])
	}
	if len(parts) > 2 {
		storageNode = strings.TrimSpace(parts[2])
	}
	if s3KeyFlag == "" {
		return fmt.Errorf("123 分享项缺少 S3KeyFlag")
	}
	shareDomain := strings.SplitN(s3KeyFlag, "-", 2)[0]
	if strings.TrimSpace(shareDomain) == "" {
		return fmt.Errorf("无法识别 123 分享域名")
	}
	toDir := strings.TrimSpace(targetDirID)
	if toDir == "" {
		toDir = "0"
	}
	var fileID, parentID int64
	_, _ = fmt.Sscanf(strings.TrimSpace(item.ID), "%d", &fileID)
	_, _ = fmt.Sscanf(toDir, "%d", &parentID)
	fileType := 0
	if item.IsDir {
		fileType = 1
	}
	line := map[string]any{
		"fileID":       fileID,
		"fileId":       fileID,
		"size":         item.Size,
		"etag":         etag,
		"type":         fileType,
		"parentFileID": parentID,
		"parentFileId": parentID,
		"fileName":     item.Name,
		"driveID":      0,
		"driveId":      0,
		"s3keyFlag":    s3KeyFlag,
		"S3KeyFlag":    s3KeyFlag,
		"StorageNode":  storageNode,
	}
	sharePwd := item.ShareToken
	bodyMap := map[string]any{
		"fileList":     []any{line},
		"shareKey":     item.ShareID,
		"sharePwd":     sharePwd,
		"currentLevel": 1,
		"superAdmin":   nil,
	}
	raw, _ := json.Marshal(bodyMap)
	host := "https://" + shareDomain + ".mshare.123pan.cn"
	loginUUID := randomHex32()
	saveURL := host + "/b/api/restful/goapi/v1/file/copy/save"
	req, _ := http.NewRequestWithContext(ctx, http.MethodPost, saveURL, bytes.NewReader(raw))
	req.Header.Set("Authorization", "Bearer "+token)
	req.Header.Set("LoginUuid", loginUUID)
	req.Header.Set("platform", "web")
	req.Header.Set("Content-Type", "application/json;charset=UTF-8")
	req.Header.Set("User-Agent", "Dart/3.12 (dart:io)")
	resp, err := r.Client.Do(req)
	if err != nil {
		return err
	}
	saveRaw, _ := io.ReadAll(io.LimitReader(resp.Body, 2<<20))
	resp.Body.Close()
	var saveRes map[string]any
	if err := json.Unmarshal(saveRaw, &saveRes); err != nil {
		return fmt.Errorf("123 转存响应解析失败")
	}
	if code := jsonAnyInt(saveRes["code"]); code != 0 {
		msg := jsonAnyString(saveRes["message"])
		if msg == "" {
			msg = fmt.Sprintf("code=%d", code)
		}
		return fmt.Errorf("123 转存失败：%s", msg)
	}
	sdata, _ := saveRes["data"].(map[string]any)
	taskID := strings.TrimSpace(jsonAnyString(sdata["taskID"]))
	if taskID == "" {
		taskID = strings.TrimSpace(jsonAnyString(sdata["taskId"]))
	}
	if taskID == "" {
		return nil
	}
	for i := 0; i < 15; i++ {
		select {
		case <-ctx.Done():
			return ctx.Err()
		case <-time.After(time.Second):
		}
		pollURL := host + "/b/api/restful/goapi/v1/file/copy/save/get?taskID=" + taskID
		preq, _ := http.NewRequestWithContext(ctx, http.MethodGet, pollURL, nil)
		preq.Header.Set("Authorization", "Bearer "+token)
		preq.Header.Set("LoginUuid", loginUUID)
		preq.Header.Set("platform", "web")
		preq.Header.Set("User-Agent", "Dart/3.12 (dart:io)")
		presp, err := r.Client.Do(preq)
		if err != nil {
			continue
		}
		praw, _ := io.ReadAll(io.LimitReader(presp.Body, 1<<20))
		presp.Body.Close()
		var pollRes map[string]any
		if json.Unmarshal(praw, &pollRes) != nil {
			continue
		}
		if code := jsonAnyInt(pollRes["code"]); code != 0 {
			if msg := strings.TrimSpace(jsonAnyString(pollRes["message"])); msg != "" {
				return fmt.Errorf("123 转存失败：%s", msg)
			}
			continue
		}
		pdata, _ := pollRes["data"].(map[string]any)
		if pdata == nil {
			continue
		}
		status := jsonAnyInt(pdata["status"])
		state := strings.ToLower(strings.TrimSpace(jsonAnyString(pdata["state"])))
		finished, _ := pdata["finished"].(bool)
		_, hasFileID := pdata["fileId"]
		_, hasFileId := pdata["FileId"]
		_, hasNewFileID := pdata["newFileId"]
		if finished || status == 2 || status == 3 || state == "success" || state == "done" || state == "2" || hasFileID || hasFileId || hasNewFileID {
			return nil
		}
	}
	return fmt.Errorf("123 转存超时或失败")
}
