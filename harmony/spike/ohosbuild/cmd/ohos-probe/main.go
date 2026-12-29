// ohos-probe 是纯 Go（CGO_ENABLED=0）的鸿蒙交叉编译探针：
// 它直接链接 shiyun-mygo 的 mobilebridge，验证 Go 解析核能在 OpenHarmony/arm64 上编出可执行文件。
package main

import (
	"encoding/json"
	"fmt"

	core "github.com/KissMeml/Shiyun/shiyun-mygo/mobilebridge"
)

func main() {
	c := core.NewCore()
	var payload struct {
		Providers []string `json:"providers"`
	}
	if err := json.Unmarshal([]byte(c.Providers()), &payload); err != nil {
		fmt.Println("providers parse error:", err)
		return
	}
	fmt.Printf("providers=%d\n", len(payload.Providers))
	if len(payload.Providers) > 0 {
		fmt.Println("first:", payload.Providers[0])
	}
}
