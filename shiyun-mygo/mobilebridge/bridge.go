// Package mobilebridge exposes the pure-Go Shiyun resolver to Swift/Kotlin
// through gomobile. Every method exchanges JSON so the native UI stays thin
// and the same parser behaviour is shared with the Windows desktop client.
package core

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"strings"
	"time"

	"github.com/KissMeml/Shiyun/shiyun-mygo/internal/parser"
)

// Core is the gomobile-bound facade. It is safe to keep one instance per app.
type Core struct{}

// NewCore creates a resolver facade. gomobile exposes this as NewCore().
func NewCore() *Core { return &Core{} }

type parsedDTO struct {
	Kind       string `json:"kind"`
	Platform   string `json:"platform"`
	ShareID    string `json:"shareId"`
	Password   string `json:"password"`
	RawURL     string `json:"rawUrl"`
	InitialDir string `json:"initialDir"`
}

func toParsedDTO(p *parser.ParsedLink) parsedDTO {
	if p == nil {
		return parsedDTO{}
	}
	return parsedDTO{
		Kind:       string(p.Kind),
		Platform:   p.Platform,
		ShareID:    p.ShareID,
		Password:   p.Password,
		RawURL:     p.RawURL,
		InitialDir: p.InitialDir,
	}
}

type resolvePayload struct {
	Parsed parsedDTO             `json:"parsed"`
	Items  []parser.ResolvedItem `json:"items"`
	Note   string                `json:"note"`
}

type itemsPayload struct {
	Items []parser.ResolvedItem `json:"items"`
}

type linkPayload struct {
	URL     string            `json:"url"`
	Headers map[string]string `json:"headers"`
}

type verifyPayload struct {
	OK       bool   `json:"ok"`
	Nickname string `json:"nickname"`
}

type loginPayload struct {
	Security string `json:"security"`
	Nickname string `json:"nickname"`
}

type providersPayload struct {
	Providers []string `json:"providers"`
}

func decodeCookies(raw string) (map[string]string, error) {
	raw = strings.TrimSpace(raw)
	if raw == "" {
		return map[string]string{}, nil
	}
	var cookies map[string]string
	if err := json.Unmarshal([]byte(raw), &cookies); err != nil {
		return nil, fmt.Errorf("invalid cookies JSON: %w", err)
	}
	if cookies == nil {
		cookies = map[string]string{}
	}
	return cookies, nil
}

func decodeItem(raw string) (parser.ResolvedItem, error) {
	var item parser.ResolvedItem
	if err := json.Unmarshal([]byte(raw), &item); err != nil {
		return item, fmt.Errorf("invalid item JSON: %w", err)
	}
	if strings.TrimSpace(item.URL) == "" && strings.TrimSpace(item.ID) == "" {
		return item, errors.New("item has neither url nor id")
	}
	return item, nil
}

func encode(v any) (string, error) {
	b, err := json.Marshal(v)
	if err != nil {
		return "", err
	}
	return string(b), nil
}

func withTimeout(seconds int) (context.Context, context.CancelFunc) {
	return context.WithTimeout(context.Background(), time.Duration(seconds)*time.Second)
}

func nonNilItems(items []parser.ResolvedItem) []parser.ResolvedItem {
	if items == nil {
		return []parser.ResolvedItem{}
	}
	return items
}

// Resolve detects a pasted link/document and resolves the share into items.
func (c *Core) Resolve(text, manualPwd, cookiesJSON string) (string, error) {
	cookies, err := decodeCookies(cookiesJSON)
	if err != nil {
		return "", err
	}
	ctx, cancel := withTimeout(75)
	defer cancel()
	r := parser.NewResolver()
	parsed, items, note, err := r.Resolve(ctx, text, strings.TrimSpace(manualPwd), cookies)
	if err != nil {
		return "", err
	}
	if parsed == nil {
		return "", errors.New("unrecognized link")
	}
	return encode(resolvePayload{Parsed: toParsedDTO(parsed), Items: nonNilItems(items), Note: note})
}

// ListShareDir expands a resolved directory item inside a share.
func (c *Core) ListShareDir(itemJSON, cookiesJSON string) (string, error) {
	item, err := decodeItem(itemJSON)
	if err != nil {
		return "", err
	}
	cookies, err := decodeCookies(cookiesJSON)
	if err != nil {
		return "", err
	}
	ctx, cancel := withTimeout(45)
	defer cancel()
	r := parser.NewResolver()
	items, err := r.ListShareDir(ctx, item, cookies)
	if err != nil {
		return "", err
	}
	return encode(itemsPayload{Items: nonNilItems(items)})
}

// ResolveDownloadLink converts a resolved item to a direct download URL.
func (c *Core) ResolveDownloadLink(itemJSON, cookiesJSON string) (string, error) {
	item, err := decodeItem(itemJSON)
	if err != nil {
		return "", err
	}
	cookies, err := decodeCookies(cookiesJSON)
	if err != nil {
		return "", err
	}
	ctx, cancel := withTimeout(45)
	defer cancel()
	r := parser.NewResolver()
	dl, headers, err := r.ResolveDownloadLink(ctx, cookies[item.Platform], item)
	if err != nil {
		return "", err
	}
	if headers == nil {
		headers = map[string]string{}
	}
	return encode(linkPayload{URL: dl, Headers: headers})
}

// ListDriveDir lists a personal drive folder using a stored Cookie/Token.
func (c *Core) ListDriveDir(platform, cookie, parentID, keyword string) (string, error) {
	ctx, cancel := withTimeout(45)
	defer cancel()
	r := parser.NewResolver()
	items, err := r.ListDriveDir(ctx, platform, cookie, parentID, keyword)
	if err != nil {
		return "", err
	}
	return encode(itemsPayload{Items: nonNilItems(items)})
}

// VerifyLoginCookie checks whether a pasted Cookie/Token is accepted.
func (c *Core) VerifyLoginCookie(platform, cookie string) (string, error) {
	ctx, cancel := withTimeout(25)
	defer cancel()
	r := parser.NewResolver()
	nick, ok := r.VerifyLoginCookie(ctx, platform, cookie)
	return encode(verifyPayload{OK: ok, Nickname: nick})
}

// LoginWithPassword signs in to platforms that support direct password login.
func (c *Core) LoginWithPassword(platform, username, password string) (string, error) {
	ctx, cancel := withTimeout(30)
	defer cancel()
	r := parser.NewResolver()
	sec, nick, err := r.LoginWithPassword(ctx, platform, username, password)
	if err != nil {
		return "", err
	}
	return encode(loginPayload{Security: sec, Nickname: nick})
}

// Providers lists built-in resolver platform keys.
func (c *Core) Providers() string {
	s, _ := encode(providersPayload{Providers: []string{
		"quark", "uc", "xunlei", "baidu", "pan123", "c139", "pan115", "aliyun",
		"tianyi", "weiyun", "wopan", "ctfile", "guangya", "feijipan", "pikpak",
		"lanzou", "ilanzou", "bilibili", "xhs", "pixiv", "weibo", "kuaishou",
		"acfun", "douyin", "github", "direct",
	}})
	return s
}
