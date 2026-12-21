# Shiyun Android 固定发布签名

本目录存放「拾云 / Shiyun」Android 正式发布的固定签名证书，CI 与本地构建共用同一张证书，保证后续版本可以原地覆盖安装。

## 目录结构

```text
repo/
├── keystore.properties        # Gradle 读取的签名配置（指向下面的 jks）
└── keystore/
    ├── shiyun-release.jks     # PKCS12 固定发布证书（RSA 4096，有效期 10000 天）
    └── README.md
```

`keystore.properties` 字段：

```properties
storeFile=keystore/shiyun-release.jks
storePassword=<见仓库根目录 keystore.properties>
keyAlias=shiyun
keyPassword=<与 storePassword 相同>
```

## 证书指纹

- **SHA-256**: `97:80:A3:19:AB:83:DB:0A:BB:22:65:BF:F2:A1:46:13:0E:FF:6F:C9:98:23:CF:8A:F0:1A:F9:AB:32:B3:B5:23`
- **SHA-1**: `37:6B:CF:30:7F:4A:0A:1E:15:9D:AD:77:4A:AC:7A:9C:69:2E:E6:11`
- 别名：`shiyun`

查看指纹：

```bash
keytool -list -v -keystore keystore/shiyun-release.jks -alias shiyun \
  -storepass "$(sed -n 's/^storePassword=//p' keystore.properties | tr -d '\r')"
```

## 注意事项

- **不要重新生成或替换 `shiyun-release.jks`**，否则新包无法覆盖安装旧包，用户必须卸载重装。
- 仓库为公开仓库，密钥与口令按当前约定随仓库提交；请勿用该证书发布官方商店包以外的敏感内容。
- 早期 CI 生成的测试签名包与固定签名不兼容：从旧测试包升级到本固定签名包需要卸载一次，之后即可原地覆盖升级。


## CI 校验

`build.yml` 在 Android 构建后会运行 `keytool -printcert -jarfile` 比对 APK 证书 SHA-256 与上面的指纹；不一致会直接阻断 Release 上传。
