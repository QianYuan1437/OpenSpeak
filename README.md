<p align="center">
  <img src="docs/assets/icon.png" width="112" alt="OpenSpeak">
</p>

<h1 align="center">OpenSpeak</h1>

<p align="center">
  开源 · 离线 · 跨平台的语音输入工具 —— 按住快捷键说话，松开即把文字打进任何应用。<br>
  Open-source, offline, cross-platform voice typing for Windows, Linux and Android.
</p>

<p align="center">
  <a href="https://github.com/QianYuan1437/OpenSpeak/releases/latest"><img src="https://img.shields.io/github/v/release/QianYuan1437/OpenSpeak?label=release" alt="release"></a>
  <a href="https://github.com/QianYuan1437/OpenSpeak/actions/workflows/release.yml"><img src="https://github.com/QianYuan1437/OpenSpeak/actions/workflows/release.yml/badge.svg" alt="build"></a>
  <a href="https://qianyuan1437.github.io/OpenSpeak/"><img src="https://img.shields.io/badge/website-pages-5B5BD6" alt="website"></a>
  <img src="https://img.shields.io/badge/license-MIT-green" alt="MIT">
</p>

---

## 功能

- **完全离线**：基于 [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx)，音频不出本机。
- **全局听写**（Windows / Linux X11）：任意应用中按住快捷键（默认 **右 Ctrl**）说话，松开即逐字键入；也可切换为“按一下开始、再按一下结束”。录音时屏幕中央出现不抢焦点的半透明胶囊浮条，实时显示识别结果（位置与透明度可在设置中调整）。
- **Android 悬浮球**：任何应用上方的麦克风悬浮球，点击开始/结束或长按说话；结果自动复制，开启无障碍服务后可直接写入输入框。
- **多模型可选**：
  | 模型 | 大小 | 说明 |
  |---|---|---|
  | SenseVoice Small（默认） | 228 MB | 中/英/日/韩/粤自动识别，带标点，CPU 上 5 秒语音约 0.1 秒出字 |
  | Paraformer 中文 Small | 79 MB | 极轻量，适合低配手机 |
  | FireRed-ASR2 CTC | 496 MB | 中英文高精度，建议 GPU |
  | Qwen3-ASR 0.6B | 837 MB | 语音大模型，多语种，建议 GPU |
- **GPU 加速**：检测到 NVIDIA 显卡时可一键下载 CUDA 加速包（cuDNN/cuBLAS 从国内 PyPI 镜像获取），无需安装 CUDA 工具包。
- **创作者麦克风适配**：自动识别 **DJI Mic / Mic Mini**、**Godox MoveLink / Virso**、**影石 Insta360 Mic Air**、RØDE、Hollyland、Saramonic、BOYA 等接收器，插入即自动切换；双发射器可按左/右声道（TX1 / TX2）单独拾音；内置自动增益，领夹麦音量小也能稳定识别。
- **实时预览 + VAD 分句**：Silero VAD 按停顿切句，长段落边说边出字。
- **识别结果优化（“优化”页）**：
  - 离线规则：去除语气词（嗯、呃、单独的“那个”）、去除口吃重复（“我我我想”→“我想”）、规范中文标点、常见术语大小写（github → GitHub）、中英文之间加空格、繁转简、去句末句号。
  - 自定义词典：专有名词表 + “错词 → 正词”替换规则，支持批量编辑。
  - AI 纠错与润色（可选）：接入本地 [Ollama](https://ollama.com)（文字不出本机；未安装时可在应用内一键安装、自动启动和下载模型）或 DeepSeek、通义千问、Claude 及任意 OpenAI 兼容接口，按上下文改正同音错别字；可选“只纠错 / 纠错并润色 / 自定义提示词”。超时或出错时自动输出规则处理后的结果。
  - “试一试”面板可即时查看优化效果；历史记录中保留优化前的原文。
- 历史记录、深浅色与 8 种主题色、中英文界面。

## 下载

前往 [Releases](https://github.com/QianYuan1437/OpenSpeak/releases)：

| 平台 | 文件 |
|---|---|
| Windows 10/11 x64 | `OpenSpeak-x.y.z-windows-x64-setup.exe`（安装版）或 `…-windows-x64.zip`（绿色版） |
| Linux x64（Ubuntu 24.04+，X11） | `OpenSpeak-x.y.z-linux-amd64.deb` 或 `…-linux-x64.tar.gz` |
| Android 7.0+ | `OpenSpeak-x.y.z-android-arm64-v8a.apk`（绝大多数手机） |

首次启动后在“模型”页一键下载模型（HuggingFace → hf-mirror → GitHub 自动切换）。

> Linux：全局快捷键与自动键入需要 X11 会话，并依赖 `xdotool`、`pulseaudio-utils`（.deb 会自动安装）。Wayland 下可在应用内听写并复制结果。

## 使用

1. 打开 OpenSpeak，下载 SenseVoice 模型。
2. 在任意应用的输入框中 **按住右 Ctrl** 说话，松开后文字自动输入。
3. Windows 右上角的收纳按钮可直接最小化到托盘。在「设置 → 启动」中开启「最小化到托盘」，普通最小化也会隐藏窗口。单击托盘图标可恢复，右键菜单可退出。
4. 设置页可更换麦克风、声道、增益、快捷键、触发方式与输出方式（模拟键入 / 粘贴 / 仅复制）。
5. 在「优化」页打开「AI 纠错与润色」。Windows 版可以将官方 Ollama 便携包安装到程序目录，并从 ModelScope、hf-mirror 或 HuggingFace 下载推荐的 qwen2.5:3b 权重。应用会校验 GGUF 文件再导入。已安装的 Ollama 可在听写时按需启动。

## Windows 安装与数据位置

安装 EXE 时选择当前账户可写、其他账户无法访问的专用目录。所有本机托管数据都保存在 openspeak.exe 旁的 profile 文件夹中。通过「模型 → 运行环境」可以打开目录或复制路径。以下路径相对于安装目录。

| 内容 | 位置 |
|---|---|
| 偏好、词典、历史和已配置的 API 密钥 | profile/shared_preferences.json |
| 语音模型和 VAD | profile/models |
| CUDA 加速包、下载缓存 | profile/gpu、profile/gpu-download |
| Ollama 程序与运行库 | profile/Ollama |
| 大模型权重、下载缓存 | profile/Ollama/models、profile/Ollama/downloads |
| 托管服务的用户目录、临时文件 | profile/Ollama/home、profile/Ollama/tmp |

卸载主程序会保留 profile。重装到同一目录可直接复用数据。迁移旧版时先退出应用和托管服务，运行安装 EXE 时可传入 /IMPORTPROFILE="旧版用户目录" 和 /IMPORTOLLAMA="旧版托管 Ollama 目录"。安装程序会复制缺失的文件，保留源文件。迁移到其他磁盘后请核对新目录和模型状态，再清理旧副本。配置文件可能包含密钥，请勿公开分享。

默认使用 SenseVoice Small INT8 和 CPU。AI 纠错默认关闭。启用后，默认连接 http://127.0.0.1:11434/v1，按需启动 Ollama。外部安装或远程服务自行管理存储。「优化」页的卸载 Ollama 操作会移除托管模型。

如有可用的 VPS HTTP CONNECT 代理，可为 OpenSpeak 进程设置 OPENSPEAK_DOWNLOAD_PROXY（例如 http://127.0.0.1:8822，需已有对应代理）。语音模型、GPU 组件、Ollama 安装包和 GGUF 下载优先使用它，连接失败后按系统环境回退。此选项不改变推理请求、局域网连接或 Ollama 服务自行发起的仓库下载。

## 从源码构建

需要 Flutter 3.41（Dart 3.11）。

```bash
flutter pub get
flutter run -d windows   # 需要 Visual Studio 2022+ 与 Windows 10/11 SDK
flutter run -d linux     # sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev libayatana-appindicator3-dev libx11-dev lld xdotool
flutter build apk --split-per-abi
```

测试：`flutter test test/text_test.dart test/refiner_test.dart`；识别引擎的集成测试需要本地模型，见 `test/models_test.dart` 顶部说明。

## 目录结构

```
lib/core/      识别引擎（后台 isolate）、录音与麦克风适配、模型/GPU 包下载、听写流程、识别结果优化（规则 + AI）
lib/ui/        界面（听写、历史、优化、模型、设置、录音浮条）
windows/runner/openspeak_native.cpp   全局快捷键（低级键盘钩子）、SendInput 键入、浮条窗口
linux/runner/openspeak_native.cc      X11 全局快捷键、浮条窗口
android/app/src/main/kotlin/…         悬浮球前台服务、无障碍输入服务
.github/workflows/                    CI 构建发布、GPU 运行库打包、Pages
docs/                                 项目主页
```

## 致谢

- [k2-fsa/sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx) —— 离线语音识别引擎与模型转换
- [FunAudioLLM/SenseVoice](https://github.com/FunAudioLLM/SenseVoice)、[FireRedTeam/FireRedASR](https://github.com/FireRedTeam/FireRedASR)、[QwenLM/Qwen3-ASR](https://github.com/QwenLM/Qwen3-ASR)、[modelscope/FunASR](https://github.com/modelscope/FunASR)（Paraformer）
- [snakers4/silero-vad](https://github.com/snakers4/silero-vad)、[BYVoid/OpenCC](https://github.com/BYVoid/OpenCC)（繁简转换表）
- 交互参考了 Superwhisper、VoiceInk、Handy 等语音输入工具

## License

MIT © QianYuan1437。各模型版权与许可归其原作者所有。
