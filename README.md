# 本地音乐播放器（iOS / IPA）

一个完全独立的本地音乐播放器 App 工程：**不读取 Apple Music 音乐库**，所有歌曲保存在 App 自己的「文稿 / 我的音乐」文件夹中。UI 与过渡动效参考 Apple Music（iOS 17）与提供的截图，应用图标为 QQ 音乐风格的原创近似图。

> ⚠️ 当前工程在 Windows 上生成。iOS 应用的编译、签名和 IPA 打包**必须在 macOS + Xcode 上完成**，Windows 无法直接产出可安装的 IPA。因此本交付包含完整 Xcode 工程 + 一键打包脚本 + 可在 Windows 直接预览的 HTML 高保真原型。

---

## 一、在 Mac 上生成 IPA

1. 将整个 `LocalMusicPlayer` 文件夹复制到 Mac。
2. 安装 Xcode 15+（命令行工具：`xcode-select --install`）。
3. 打开终端，进入该文件夹：

```bash
cd /path/to/LocalMusicPlayer
chmod +x build_ipa.sh
bash build_ipa.sh
```

执行后得到：

- `build/LocalMusicPlayer.ipa` —— 未签名 IPA，可用 **AltStore / Sideloadly / 爱思助手** 等工具重签名后安装到手机。
- `build/LocalMusicPlayer.xcarchive` —— Xcode 归档。

如果你有 Apple 开发者团队 ID，可以生成正式签名的 IPA：

```bash
DEVELOPMENT_TEAM=你的TEAM_ID bash build_ipa.sh
```

签名后的 IPA 位于 `build/export/LocalMusicPlayer.ipa`。

> 也可以直接用 Xcode 打开 `LocalMusicPlayer.xcodeproj`，在 Signing 里选择自己的 Team，然后 Product → Archive → Distribute App。

---

## 二、用 GitHub Actions 在云端生成 IPA（无需 Mac）

工程已内置 `.github/workflows/build-ipa.yml`，推到 GitHub 后由 macOS Runner 自动构建并上传 IPA。

步骤：

1. 在 GitHub 新建一个仓库（例如 `local-music-player`）。
2. 把本工程文件夹内容上传到该仓库（可用网页上传 ZIP 解压后的全部文件，或命令行 `git init && git add . && git commit -m init && git remote add origin <仓库地址> && git push -u origin main`）。
3. 进入仓库的 **Actions** 页面，找到 **Build Local Music Player IPA**，点击 **Run workflow**（推送到 main/master 也会自动触发）。
4. 构建完成后，在本次 run 的页面底部 **Artifacts** 区下载 `LocalMusicPlayer-IPA`，解压得到 `LocalMusicPlayer.ipa`。

说明：

- 该 IPA 为**未签名 IPA**，适合用 AltStore / Sideloadly / 爱思助手等工具重签名安装到 iPhone/iPad。
- 工作流使用 `macos-14` Runner + 系统自带 Xcode，无需你配置开发者账号。
- 若要用自己的证书签名，可在本机用 `DEVELOPMENT_TEAM=你的TEAM_ID bash build_ipa.sh`，或基于该工作流增加签名证书 Secret。

---

## 三、功能

- **资料库**：播放列表 / 艺人 / 专辑 / 歌曲 / 合辑 / 已下载，最近添加专辑网格。
- **歌曲列表**：搜索、播放、随机播放、字母索引、收藏、加入播放队列。
- **本地文件夹**：App 内的 `Documents/我的音乐`，可通过「文件 App」导入整个文件夹或多个文件；也支持从其他 App 分享音频到本 App。
- **播放引擎**：AVPlayer，支持 MP3、AAC、M4A、WAV、AIFF、ALAC、FLAC、CAF、M4B 等常见格式；播放/暂停、上下曲、进度拖动、音量、随机、单曲/列表循环。
- **歌词显示**：自动读取同名 `.lrc` 文件，或文件内嵌歌词；支持标准 LRC 与纯文本歌词；逐行高亮、模糊过渡、自动滚动，效果参考截图。
- **正在播放页**：专辑取色模糊渐变背景、顶部迷你信息栏、收藏/更多菜单、歌词/封面切换、播放控制、音量条、播放队列弹层。
- **内置演示曲目**：首次启动会复制 3 首示例音频 + 封面 + LRC 到音乐文件夹，可直接试听（纯音演示，非真实歌曲）。

## 四、导入自己的音乐

1. 打开 App，点击资料库左上角「从文件导入」图标。
2. 选择「导入整个文件夹」或「选择音乐文件」。
3. 歌曲会被复制到 `文稿 / 我的音乐`，不会修改原文件，也不读取系统音乐库。
4. 歌词文件与音频放在同一文件夹并保持同名，例如 ` song.mp3 ` + ` song.lrc `。

也可以通过 macOS Finder（文件共享）或 Xcode 的 Devices 面板，把文件直接放进 App 的 Documents/我的音乐 目录。

## 五、自定义

- **Bundle ID**：在 `LocalMusicPlayer.xcodeproj/project.pbxproj` 中搜索 `PRODUCT_BUNDLE_IDENTIFIER`，默认是 `com.example.LocalMusicPlayer`。
- **App 名称**：`LocalMusicPlayer/Info.plist` 中的 `CFBundleDisplayName`。
- **App 图标**：替换 `LocalMusicPlayer/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png`（1024×1024）。当前图标为 QQ 音乐风格原创近似图，非官方 logo。
- **扩展格式**：如需 OGG / WMA / APE 等 AVPlayer 不支持的格式，可在工程中接入 MobileVLCKit 并把播放引擎替换为 VLC 播放器；当前版本保留 AVFoundation 原生方案以保证工程零外部依赖。

## 六、目录说明

```
LocalMusicPlayer/
├── .github/workflows/build-ipa.yml      # GitHub Actions 云端构建
├── LocalMusicPlayer.xcodeproj/          # Xcode 工程
├── LocalMusicPlayer/                    # SwiftUI 源码与资源
│   ├── Models/                          # 歌曲、歌词、资料库
│   ├── Audio/                           # 播放引擎
│   ├── Views/                           # 全部界面
│   ├── Resources/Assets.xcassets/       # 图标与强调色
│   └── Resources/DemoMusic/             # 演示音频、歌词、封面
├── Tools/                               # 资源与工程生成脚本
├── preview/index.html                   # Windows 可直接预览的 UI 原型
├── build_ipa.sh                         # 一键打包 IPA
├── ExportOptions.plist                  # 签名导出配置
└── .gitignore                           # 忽略构建产物
```
