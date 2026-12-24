# 拾光游戏窗 · Shiguang Arcade

在 Mac 上打开 4399 的老游戏，也能用笔记本键盘和朋友一起试试双人操作。拾光用 Swift、AppKit 和 WebKit 做窗口，用 [Ruffle](https://github.com/ruffle-rs/ruffle) 播放 Flash 内容。无需安装 Adobe Flash 或浏览器扩展。

![拾光游戏窗首页，含西游系列入口、双人试键、收藏与本地 SWF](docs/home.png)

**1.3 · Apple Silicon · macOS 14 及以上**　[构建](#从源码构建) · [键盘操作](#键盘操作) · [兼容性](#兼容性与数据) · [开发说明](#开发与测试)

## 从源码构建

需要能使用 Swift 编译器和 macOS SDK 的 Xcode 或 Command Line Tools，以及 Python 3。可以用 `xcode-select --install` 安装 Apple 命令行工具。构建无需 Node.js 或 npm。

```bash
git clone https://github.com/Kshorvvv/ShiguangArcade.git
cd ShiguangArcade
bash Tools/build.sh release
open "Build/Release/拾光游戏窗.app"
```

首次构建从 npm 下载约 21 MB 的 Ruffle 包，按固定 SHA-256 校验后缓存在 `Vendor/`。后续构建会重新校验缓存。脚本在本地签名，未做 Apple 公证。要保留应用，可把生成的 `.app` 拖到自己的「应用程序」目录。

## 键盘操作

首页默认选中《造梦西游 4》。选择代数后点「进入游戏」，或按 **⌘L** 输入 4399 的 HTTPS 网址或游戏编号，例如 `118482_4`。需要登录时在官网页面完成。

| 快捷键 | 操作 |
| --- | --- |
| ⌘4 | 打开《造梦西游 4》官网游戏页 |
| ⌘2 | 在网页内切换上排数字键和数字小键盘 |
| ⌘K / ⌘/ | 打开双人试键页 / 在当前页查看操作说明 |
| ⌘0 / ⌘= / ⌘− | 适配或还原画面 / 放大 / 缩小 |
| ⌃⌘F | 切换全屏 |
| ⌘D | 收藏或取消收藏当前游戏页 |
| ⌘O | 打开本地单文件 SWF |
| ⇧⌘H / ⌘[ / ⌘] | 首页 / 后退 / 前进 |

**没有独立数字小键盘？** 先进试键页，切到英文输入法，点一下页面。按上排 1，观察原始键码。按 ⌘2 再按 1，看看 `Digit1` 是否变为 `Numpad1`。试键页会把两种数字画在同一个键帽上。实际双人操作还取决于游戏键位和实体键盘能同时识别的按键。登录前建议关闭映射。

试键、回首页、刷新和打开文件都会离开或重载当前页面。游戏中请先保存进度。

## 兼容性与数据

- **网页游戏**　游戏由网站提供。主窗口导航限于 4399.com 及其子域的 HTTPS 页面，网页仍可加载其他来源的子页面与资源。收藏保存在本机，登录状态由应用自己的 WebKit 数据存储管理。
- **造梦西游 4**　1.3 开发版曾验证到标题和存档列表。进入关卡、实战双人操作和保存进度尚未完整验证。首次加载可能出现黑底，若提示启动配置失败或后续资源长时间未加载，可在还未进入角色时按 ⌘R 重试。平台改版和网络限制都可能影响结果。
- **其他入口**　首页也列出《拳王 Wing》《死神 VS 火影》和 H5 版《黄金矿工双人版》。不同游戏的 ActionScript 支持、登录方式和联网要求各异，首页入口不保证完整通关。
- **本地 SWF**　只打开有权使用、来源可信且小于 96 MiB 的独立文件。本地播放器限制网络和脚本交互，依赖外部文件或服务器的内容可能无法播放。

## 开发与测试

`Sources/Browser.swift` 管理 WebKit、导航及资源加载，`Sources/Controls.swift` 处理窗口和键码。`Home/` 包含首页和试键页。`Tools/scenery.py` 与 `Tools/icon.swift` 分别生成首页插画与应用图标。

普通页面使用 Ruffle 0.8.0。为兼容四代的 AMF 对象引用，指定游戏框使用 0.7.0。相关适配在 `engine.js`、`Journey.swift` 与 `Tools/journey-engine.py`。仅该游戏框可通过 `channel.js` 和 `GameChannel.swift` 请求限定游戏服务器的 TCP 连接，连接前检查服务器的 Flash 端口策略。游戏协议使用原有 TCP 连接，不提供网页 HTTPS 的传输保证。

```bash
# 离线语法、模拟消息及 Flash 域策略测试，需要 Node.js 22 和 Swift
bash Tools/test.sh

# 可选。使用临时 WebKit 数据的测试版，生成不带个人收藏的首页预览
bash Tools/build.sh qa
Build/ArcadeQA.app/Contents/MacOS/Shiguang --home-preview
```

测试版会输出调试信息，请勿登录真实账号。反馈问题时请提供 macOS 版本、游戏公开链接、卡住的界面和复现步骤。请勿提交账号、Cookie、存档或未脱敏的日志。

## 许可

原创代码、插画与文档采用 [MIT](LICENSE) 许可。Ruffle 的版本、改动和许可见 [第三方说明](THIRD_PARTY.md)。本项目与 4399 及各游戏厂商无隶属关系，仓库不包含商业游戏本体、素材或存档。
