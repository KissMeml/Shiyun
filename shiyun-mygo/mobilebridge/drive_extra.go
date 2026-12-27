package core

import (
	"encoding/json"
	"fmt"
	"strings"

	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/parser"
)

// FetchQuota returns used/total storage bytes for a signed-in drive account.
func (c *Core) FetchQuota(platform, cookie string) (string, error) {
	ctx, cancel := withTimeout(20)
	defer cancel()
	r := parser.NewResolver()
	quota, err := r.FetchQuota(ctx, strings.ToLower(strings.TrimSpace(platform)), cookie)
	if err != nil {
		return "", err
	}
	if quota == nil {
		return "", fmt.Errorf("该平台暂不支持容量查询")
	}
	raw, _ := json.Marshal(struct {
		UsedBytes  int64 `json:"usedBytes"`
		TotalBytes int64 `json:"totalBytes"`
	}{UsedBytes: quota.UsedBytes, TotalBytes: quota.TotalBytes})
	return string(raw), nil
}

// DeleteDriveItems deletes one or more drive items.
func (c *Core) DeleteDriveItems(platform, cookie, itemsJSON string) (string, error) {
	var items []parser.ResolvedItem
	if err := json.Unmarshal([]byte(itemsJSON), &items); err != nil {
		return "", err
	}
	ctx, cancel := withTimeout(45)
	defer cancel()
	r := parser.NewResolver()
	if err := r.DeleteDriveItems(ctx, strings.ToLower(strings.TrimSpace(platform)), cookie, items); err != nil {
		return "", err
	}
	return "{}", nil
}

// RenameDriveItem renames a single drive item.
func (c *Core) RenameDriveItem(platform, cookie, itemJSON, newName string) (string, error) {
	var item parser.ResolvedItem
	if err := json.Unmarshal([]byte(itemJSON), &item); err != nil {
		return "", err
	}
	ctx, cancel := withTimeout(30)
	defer cancel()
	r := parser.NewResolver()
	if err := r.RenameDriveItem(ctx, strings.ToLower(strings.TrimSpace(platform)), cookie, item, newName); err != nil {
		return "", err
	}
	return "{}", nil
}

// CreateFolder creates a folder under parentID.
func (c *Core) CreateFolder(platform, cookie, parentID, name string) (string, error) {
	ctx, cancel := withTimeout(30)
	defer cancel()
	r := parser.NewResolver()
	if err := r.CreateFolder(ctx, strings.ToLower(strings.TrimSpace(platform)), cookie, parentID, name); err != nil {
		return "", err
	}
	return "{}", nil
}

// CreateShareLink is implemented in share_extra.go.

// MoveDriveItems moves selected drive items into destParentID.
func (c *Core) MoveDriveItems(platform, cookie, itemsJSON, destParentID string) (string, error) {
	var items []parser.ResolvedItem
	if err := json.Unmarshal([]byte(itemsJSON), &items); err != nil {
		return "", err
	}
	ctx, cancel := withTimeout(45)
	defer cancel()
	r := parser.NewResolver()
	if err := r.MoveDriveItems(ctx, strings.ToLower(strings.TrimSpace(platform)), cookie, items, destParentID); err != nil {
		return "", err
	}
	return "{}", nil
}

// UploadLocalFile uploads a local file to the signed-in drive folder.
func (c *Core) UploadLocalFile(platform, cookie, parentID, localPath string) (string, error) {
	ctx, cancel := withTimeout(180)
	defer cancel()
	r := parser.NewResolver()
	if err := r.UploadLocalFile(ctx, strings.ToLower(strings.TrimSpace(platform)), cookie, parentID, localPath); err != nil {
		return "", err
	}
	return "{}", nil
}
