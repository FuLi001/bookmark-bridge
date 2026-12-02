# Bookmark Bridge

<p align="center">
  <strong>简体中文</strong> | <a href="./README_EN.md">English</a>
</p>

本项目的初衷是在 Mac 上本地、自动、双向同步 Safari 和 Chrome 的书签。

虽然 Apple 官方为 Chrome 提供了 iCloud 扩展，也能实现类似功能，但可能遇到同步延迟、不同浏览器目录层级导致重复书签，以及书签散落到“其他书签”等目录的问题。

Bookmark Bridge 根据作者的实际需求，将同步范围明确限定为 Safari“个人收藏”和 Chrome“书签栏”，让两个浏览器顶部书签栏中的内容保持同步，同时保留两个浏览器原生的根目录层级，更符合日常使用习惯。

Bookmark Bridge 仅支持 macOS，不支持 Windows、Linux 或其他系统，因为通常只有 Mac 用户会同时使用 Safari 和 Chrome。

<img width="1352" height="207" alt="Snipaste_2026-07-14_02-33-11" src="https://github.com/user-attachments/assets/9b3e132c-7760-4fb6-892f-077c242c4da2" />

## 特点

- 双向同步文件夹、书签标题、网址和顺序
- Safari“个人收藏”与 Chrome“书签栏”直接映射，不制造额外嵌套层级
- 支持分别指定 Safari 和 Chrome 中任意可写书签文件夹；默认仍为“个人收藏 ↔ 书签栏”
- Chrome 变化通过书签事件上报，Safari 每 3 秒进行本地只读比较
- Chrome 到 Safari 通常约需 1–4 秒；Safari 到 Chrome 通常约需 2–6 秒，偶尔可能需要几十秒
- 首次使用可选择安全合并、采用 Safari 或采用 Chrome
- 两边同时发生不同变化时暂停同步，不擅自覆盖
- 关键节点自动备份、内容去重，日常连续同步每小时保留一个检查点
- 只通过 `127.0.0.1:17315` 本地通信，不上传云端
- 支持 Apple 芯片与 Intel Mac，最低 macOS 13

## 同步范围

| Safari | Chrome | 是否同步 |
| --- | --- | --- |
| 个人收藏 | 书签栏 | 是 |
| 阅读列表 | - | 否 |
| - | 其他书签 | 否 |
| - | 移动设备书签 | 否 |

表格列出的是默认同步范围。`1.0.1` 起可从菜单栏分别选择 Safari 和 Chrome 中的其他书签文件夹；Safari 阅读列表和 Chrome 受管理目录不会出现在可选列表中。

## 安装

1. 从 [Releases](https://github.com/FuLi001/bookmark-bridge/releases/latest) 下载最新压缩包并解压。
2. 将整个 `Bookmark Bridge 1.0.2` 文件夹移入“应用程序”。
3. 按住 Control 点击 `Bookmark Bridge.app`，选择“打开”。应用为自签名版本，首次运行可能需要在“系统设置 > 隐私与安全性”中选择“仍要打开”。
4. 从菜单栏书签图标打开完全磁盘访问权限设置，为 Bookmark Bridge 授权后重启应用。
5. 打开 `chrome://extensions`，开启开发者模式，选择“加载已解压的扩展程序”，加载 `Bookmark Bridge Chrome Extension` 文件夹。
6. 等菜单显示两边数量后，优先选择“初始化：安全合并两边”，检查结果并开启“自动双向同步”。

安装包内的 `使用说明.txt` 包含完整教程、冲突处理、备份与卸载步骤。

## 自定义同步目录

默认状态保持不变：Safari“个人收藏”与 Chrome“书签栏”互相同步。

点击菜单栏中的 **Safari：个人收藏** 或 **Chrome：书签栏**，可以分别选择其他书签文件夹。目录使用 Safari UUID 和 Chrome 书签节点 ID 保存，因此重命名后仍能继续识别。更换任意一边的目录时，Bookmark Bridge 会暂停自动同步并清除旧基线，但不会立即修改书签；请检查菜单中显示的新路径，然后重新选择安全合并、采用 Safari 或采用 Chrome。

如果所选目录之后被删除，自动同步会暂停并显示错误，不会悄悄退回默认目录。菜单中的 **恢复默认目录（个人收藏 ↔ 书签栏）** 可以随时恢复原始设置，恢复后同样需要重新初始化。

## 运行条件

- Bookmark Bridge 菜单栏应用必须运行，建议加入 macOS 登录项。
- Safari 不必一直开启。
- Chrome 关闭期间无法执行 Chrome 侧修改，重新打开后会继续同步。
- Mac 睡眠期间暂停，唤醒后恢复。

### 为什么 Safari 到 Chrome 有时较慢

Safari 没有提供公开的书签变更通知接口。Bookmark Bridge 只能定期读取 Safari 的本地书签文件并比较内容，而 Safari 有时会延迟把编辑结果写入磁盘，因此 Safari 到 Chrome 通常需要几秒，偶尔可能延长到几十秒。Chrome 的 Manifest V3 后台扩展被系统休眠时，也可能叠加最多约 30 秒的等待。程序检测到实际变化后才会写入另一边，不会为了追求速度持续改写书签文件。

## 安全设计

Safari 没有提供公开的书签扩展写入 API，因此桌面程序会在获得完全磁盘访问权限后读写 `~/Library/Safari/Bookmarks.plist`。Chrome 侧只使用官方 `chrome.bookmarks` API。

备份策略：手动初始化、合并与冲突处理会在写入前保留关键节点；普通自动同步每个浏览器每小时最多新增一个检查点。相同书签内容只保存一份，Safari 的 UUID 和同步元数据变化不会产生重复备份。备份仍分别使用完整 Safari plist 与 Chrome 同步目录 JSON。

菜单“备份保存时间”可选 7、14、30 或 90 天，默认 30 天，最少 7 天。启动后及每天自动清理过期备份（包括旧版本产生的备份），更改时限后立即清理。重复内容再次出现会刷新该备份的保留时间。容量取决于书签规模与变更频率，不保证低于 500MB；缩短保存时间可进一步控制占用。普通同步的每次中间状态不会单独保留。

### 1.0.2 备份修复

修复重复同步指令及无实际书签变化时仍可能生成大量备份、导致磁盘占用异常的问题。推荐旧版用户升级。旧版备份不会立即全部去重或删除，而是按所选保存期限清理；选择“无限期”则不会自动删除。

菜单还提供“无限期”保留选项，选中后不自动删除过期备份。“立即备份一次”会保存 Safari 完整书签文件，并请求 Chrome 回传当前同步目录的最新内容；Chrome 未连接时最多等待 25 秒，然后分别报告两边的结果。手动备份不受每小时检查点限制，内容相同时复用已有文件并刷新保留时间。默认保存时间仍为 30 天。

默认备份目录：

```text
~/Library/Application Support/BookmarkBridge/Backups
```

尽管程序带有备份和冲突保护，首次使用前仍建议分别从 Safari 与 Chrome 手动导出一次书签。

## 从源码构建

需要 macOS 13+、Swift 6 和 macOS SDK。

```bash
swift run BookmarkBridgeChecks
zsh scripts/package-app.sh
```

生成内容：

```text
outputs/Bookmark Bridge.app
outputs/Bookmark Bridge Chrome Extension/
```

构建 Apple 芯片与 Intel 通用分享包：

```bash
zsh scripts/package-distribution.sh
```

## 项目结构

```text
Sources/BookmarkBridgeCore/   书签模型、合并和 Safari 存储
Sources/BookmarkBridge/       菜单栏应用与本地 HTTP 服务
ChromeExtension/              Chrome Manifest V3 扩展
Sources/BookmarkBridgeChecks/ 无需真实浏览器的安全检查
Distribution/                 分享包内的中文说明
scripts/                      构建与打包脚本
```

## 隐私

项目不包含遥测、账号系统或云端服务。Safari 与 Chrome 的书签内容仅在本机处理。源码、Issue 和日志中请勿提交真实书签文件或备份。

## 许可证

[MIT License](LICENSE)
