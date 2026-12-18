# 口袋 · 原生版（SwiftUI）

和 PWA 同一套后端（`../pocket/server`），前端换成纯原生 SwiftUI。

## 为什么是这个结构

没有 Mac → 用 GitHub 的 macOS 构建机编译，本地只负责签名安装。

```
你 push 代码 → GitHub Actions（macOS 云端）→ 未签名 Pocket.ipa
                                                    ↓
                           Windows 上 Sideloadly + 免费 Apple ID 签名
                                                    ↓
                                               USB 装到 iPhone
```

## 一次性准备

### 1. 推到 GitHub

在 GitHub 建一个**公开**仓库（公开仓库的 macOS 构建分钟数免费且不限量），然后：

```bash
cd pocket-native
git init
git add .
git commit -m "pocket native"
git branch -M main
git remote add origin https://github.com/<你的用户名>/pocket-native.git
git push -u origin main
```

### 2. 云端构建

仓库页 → **Actions** → 左侧 **Build IPA** → **Run workflow**。
等 5~8 分钟，跑完后在该次运行页面底部下载 `Pocket-ipa` 压缩包，解压出 `Pocket.ipa`。

> 之后每次改代码 push 上去会自动重新构建。

### 3. 签名并安装

Windows 上装 [Sideloadly](https://sideloadly.io/)（以及 iTunes 或 Apple Devices，提供 USB 驱动）：

1. USB 连 iPhone，解锁并点「信任」
2. 把 `Pocket.ipa` 拖进 Sideloadly
3. Apple ID 填你的免费账号，点 Start
4. 手机上：设置 → 通用 → VPN与设备管理 → 信任该开发者
5. iOS 16+ 还要：设置 → 隐私与安全性 → **开发者模式** → 打开（会重启）

## 7 天续签

免费证书 7 天过期，App 会打不开（**数据还在，别卸载**）。

- 最省事：再跑一次 Sideloadly 签同一个 ipa（不用重新构建，10 秒）
- 全自动：装 AltStore，电脑开着且同 WiFi 时会自己续
- 免电脑：SideStore（手机本地续签）

## 代码结构

```
project.yml                 XcodeGen 工程描述（bundle id / 版本 / 图标）
Sources/
  PocketApp.swift           入口
  Theme.swift               配色
  API.swift                 接口 + 模型 + 写作模板
  Store.swift               状态、本地持久化（Application Support/schedule.json）、同步
  RootView.swift            底部四个 tab
  ScheduleView.swift        排班月历 + 班次编辑 + 服务器地址设置
  TransferView.swift        文字 / 文件互传
  CommandView.swift         远程命令 + 轮询输出
  WriteView.swift           AI 改写
Resources/Assets.xcassets   图标、强调色
.github/workflows/build-ipa.yml
tools/                      图标生成脚本（可选）
```

## 服务器地址

默认 `https://desktop-4mjb8at.tail15a27.ts.net`，App 内「排班」页右上角齿轮可改。
手机需要连上 Tailscale 才能访问；电脑关机时排班仍可离线使用，其余功能需电脑在线。
