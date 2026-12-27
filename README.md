# Gemini 极其猫 · 银杏教室午后（4K 静态 + WebGL2 HDR 60fps 动态壁纸）

> 一套融合 **B 站正版 Gemini 极其猫**、**人卫第 10 版《内外妇儿》教材**、**为医（23,045 / 刷题榜第 1 名）笔记本界面**与 **DeepSeek / Grok 迷你 Q 版手办**的桌面壁纸开源项目 —— 同时交付 **4K 静态主图**、**纯代码 WebGL2 线性光 HDR 实时交互壁纸**（零外链 CDN，开箱导入 Wallpaper Engine / Lively）以及 **12 秒 60fps 无缝循环 MP4**。

![Gemini 极其猫 · 银杏教室午后](assets/wallpaper/gemini_classroom_ginkgo_1080p.png)

---

## ✨ 交付内容一览

| 产物 | 规格 / 路径 | 说明 |
| :--- | :--- | :--- |
| **4K 静态主壁纸（16:9）** | `assets/wallpaper/gemini_classroom_ginkgo_4k.png` | `3840×2160` RGB PNG，电影级 HDR 逆光与焦散 |
| **原生 16:10 静态主壁纸** | `assets/wallpaper/gemini_classroom_ginkgo_16x10_2560x1600.png` | `2560×1600` RGB PNG（真 16:10 零拉伸/零模糊边） |
| **1080p 轻量静态图** | `assets/wallpaper/gemini_classroom_ginkgo_1080p.png` | `1920×1080` RGB PNG |
| **WebGL2 实时动态壁纸** | `wallpaper/index.html` + `wallpaper/project.json` | 零外链 CDN，可直接导入 Wallpaper Engine / Lively |
| **12s 60fps 无缝循环视频** | `assets/wallpaper/gemini_classroom_ginkgo_live_1080p_60fps.mp4` | `h264 · yuv420p · 1920×1080 · 60fps · 12.0s`（`MSE = 2.833`） |
| **4 处 100% 局部质检图** | `assets/wallpaper/qa_4up_crops.png` | 五官/项链/转笔、为医屏幕、双人手办遮挡、原生错位书脊 |
| **动态关键帧抽检图** | `assets/wallpaper/qa_live_keyframes.png` | `t = 0s / 3s / 6s / 11.98s` 无缝闭环校验 |
| **角色穿搭图鉴** | `lookbook.html` + `assets/characters/` | Classic 原版礼服及 Look 1～3 日常穿搭预览 |

### 局部细节质检
![4 处 100% 局部质检图](assets/wallpaper/qa_4up_crops.png)

### 动态壁纸关键帧（12s 60fps 无缝闭环）
![动态壁纸关键帧](assets/wallpaper/qa_live_keyframes.png)

---

## 🌌 WebGL2 / GLSL 实时渲染特性

- **RGBA16F 线性光光学辉光（HDR Optical Bloom）**：在物理线性光空间提取高光并做多级可分离高斯辉光，带柔和呼吸脉冲与 ACES 电影级高光滚降。
- **斜射丁达尔体积光束（Tyndall God Rays）**：源自右上银杏大窗，自动对右侧笔记本屏幕做局部衰减以保持文字刀锋清晰。
- **真 Alpha 窗口裁切飘落银杏叶**：3 层景深、自定义贝塞尔扇形叶片与 3D 翻滚漂移，严格裁切在 Gemini 与窗框**背后**。
- **柔和发丝 / 猫尾微风轻拂 + 光斑闪烁**：通过 `hair_sway_mask.png` 与 `shimmer_mask.png` 精准驱动，绝不拉伸脸部、屏幕文字与书脊。
- **室内散景空气光尘（Bokeh Dust Motes）**：与主时钟严格周期同步（`T = 12.0s`）。
- **实时交互开关**：浏览器右下角悬停 `⚙` 或 Wallpaper Engine 属性面板可实时调节：HDR 辉光强度、丁达尔光束、落叶数量、鼠标 3D 视差、极简毛玻璃时钟。

---

## 🚀 使用方式

### 1. Wallpaper Engine 导入（推荐）
1. 打开 **Wallpaper Engine → 制作壁纸 / 打开壁纸**；
2. 选择本仓库下的 `wallpaper/project.json` 即可导入；
3. 在右侧属性栏自由调整辉光强度、光束、银杏落叶数量、视差与时钟。

### 2. Lively Wallpaper / 视频壁纸
- **交互版**：直接拖入 `wallpaper/index.html`；
- **低占用视频版**：直接拖入 `assets/wallpaper/gemini_classroom_ginkgo_live_1080p_60fps.mp4`。

### 3. 本地浏览器预览
```bash
cd wallpaper
python -m http.server 8080
# 浏览器打开 http://127.0.0.1:8080/index.html
```

### 4. 重新导出 12s 60fps 无缝 MP4（需 Python + Playwright Edge + FFmpeg）
```bash
pip install playwright pillow numpy scipy
python scripts/export_live_mp4.py
```

### 5. Windows 开机自启脚本（自动适配 `16:9` / `16:10`，无需管理员权限）
提供开箱即用的开机自启方案，自动检测 **Wallpaper Engine**（优先）或 **Lively Wallpaper**，并**自动识别主屏幕比例**：

- **识别为 `16:9`**（如 `1920×1080`、`2560×1440`、`3840×2160`）：自动采用 **`16:9`** 原生比例（静态模式加载 `gemini_classroom_ginkgo_4k.png`）。
- **识别为 `16:10`**（如 `2560×1600`、`1920×1200`）：自动采用 **`16:10`** 原生比例（静态模式加载 `gemini_classroom_ginkgo_16x10_2560x1600.png`，零模糊边、零拉伸；实时网页版使用无模糊边的等比 `cover`）。

支持 3 种模式：`-Mode web`（WebGL2 实时版）、`-Mode video`（1080p 60fps MP4）、`-Mode image`（原生 4K / 16:10 静态图），也支持通过 `-Aspect auto | 16:9 | 16:10` 手动覆盖。

- **一键双击管理**：运行 `scripts/开机自启_安装与卸载.bat`，按菜单选择安装 / 测试启动 / 卸载。
- **PowerShell 命令行**：
```powershell
# 安装开机自启（默认：自动检测引擎与屏幕比例 + WebGL2 实时版，开机延迟 8s）
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\install_startup.ps1

# 指定 Lively + 自动识别 16:9 / 16:10 原生静态图
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\install_startup.ps1 -Engine lively -Mode image

# 指定 Lively + MP4 低占用视频版
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\install_startup.ps1 -Engine lively -Mode video -DelaySeconds 10

# 无副作用自检（验证自动识别结果与目标文件）
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\start_wallpaper.ps1 -Engine auto -Mode image -DryRun
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\start_wallpaper.ps1 -Engine auto -Mode image -Aspect 16:9 -DryRun
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\start_wallpaper.ps1 -Engine auto -Mode image -Aspect 16:10 -DryRun

# 一键卸载开机自启
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\install_startup.ps1 -Uninstall
```

---

## 📁 目录结构

```text
gemini-catgirl-wallpaper/
├── assets/
│   ├── characters/          # Gemini 极其猫正版设定基准与 Look 1～3 穿搭
│   └── wallpaper/           # 4K / 1080p 静态成品、60fps 无缝 MP4 与质检图
├── scripts/
│   ├── prep_live_assets.py       # 生成窗口/发丝/高光蒙版与元信息
│   ├── export_live_mp4.py        # 无头 Edge WebGL2 确定性渲染 + FFmpeg 压制
│   ├── start_wallpaper.ps1       # 自动检测 Wallpaper Engine / Lively 启动脚本
│   ├── install_startup.ps1       # 安装 / 卸载 Windows 开机自启快捷方式
│   └── 开机自启_安装与卸载.bat   # 双击菜单入口
├── wallpaper/
│   ├── assets/              # WebGL2 贴图与蒙版资源（含 true-alpha window_mask_alpha.png）
│   ├── index.html           # 纯代码 WebGL2 / GLSL 实时渲染主入口（零外链）
│   └── project.json         # Wallpaper Engine 配置清单
├── lookbook.html            # 角色穿搭图鉴
├── LICENSE                  # MIT License（代码与 Shader）
└── README.md
```

---

## 📜 开源协议与致谢

- **代码、GLSL Shader、脚本与工程配置**：基于 [MIT License](LICENSE) 开源，欢迎学习、二改与自用。
- **角色二创设定致谢**：Gemini 极其猫、DeepSeek 鲸鱼娘、Grok 娘等 AI 拟人二创形象设计灵感来源于 B 站创作者 **ZipZipPipe**（`CC BY-NC-SA 4.0`，请遵守非商用署名共享原则，禁止用于商业用途）。
- **教材参考**：画面中《内科学 / 外科学 / 妇产科学 / 儿科学》第 10 版为致敬临床医学生日常复习场景的艺术创作，相关版式权利归原出版社所有。
