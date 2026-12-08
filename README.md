# devcontainer-godot

[![Verify Image](https://github.com/hsz1273327/devcontainer-godot/actions/workflows/verify.yml/badge.svg)](https://github.com/hsz1273327/devcontainer-godot/actions/workflows/verify.yml)
[![Release](https://github.com/hsz1273327/devcontainer-godot/actions/workflows/release.yml/badge.svg)](https://github.com/hsz1273327/devcontainer-godot/actions/workflows/release.yml)

**English** | [简体中文](#简体中文)

Standardized, lightweight, reproducible multi-architecture (`linux/amd64`, `linux/arm64`) Godot Dev Container images with **GDScript (`standard`)** and **`.NET / C#` (`dotnet`)** variants, **Xvfb + Mesa (`llvmpipe` / `lavapipe`) offscreen rendering & screenshot capture**, `gdtoolkit`, and a full C/C++ GDExtension toolchain. Designed for [`hsz1273327/workspace-mcp`](https://github.com/hsz1273327/workspace-mcp), VS Code Dev Containers, and `devcontainer` CLI.

---

## Features & Included Tools

| Category | Tool / Component | Default Version / Notes |
| :--- | :--- | :--- |
| **Godot Engine** | `godot`, `godot4`, `godot-xvfb` | `4.7.2-stable` (`ARG GODOT_VERSION=4.7.2`, `VARIANT=standard\|dotnet`) |
| **Offscreen Rendering** | `xvfb-run`, Mesa `llvmpipe` (OpenGL3) & `lavapipe` (Vulkan) | `godot-xvfb` wrapper in `/usr/local/bin` for GPU-free visual UI capture |
| **Fonts** | `fontconfig`, `fonts-dejavu-core`, `fonts-noto-cjk` | Prevents missing-glyph boxes in English & Chinese UI screenshots |
| **GDScript Toolkit** | `gdlint`, `gdformat`, `gdparse`, `gdradon` | `gdtoolkit 4.5.0` (isolated venv in `/opt/gdtoolkit`, linked to `/usr/local/bin`) |
| **C/C++ GDExtension** | `gcc`, `g++`, `scons`, `cmake`, `ninja`, `make`, `pkg-config` | Ready for `godot-cpp` / native performance extensions |
| **.NET Variant (Optional)** | `.NET SDK 8.0` + `GodotSharp` | Included when `VARIANT=dotnet` (`godot4.7.2-dotnet-v0.2.0`) |
| **Local Git** | `git`, `openssh-client` | Global `safe.directory '*'` |
| **Search & CLI** | `ripgrep` (`rg`), `fd`, `jq`, `curl`, `unzip`, `bash` | Preinstalled for fast code search and scripting |
| **User & Cache** | Non-root `dev` (`1000:1000`), passwordless `sudo` | Writable `/cache` (`XDG_*`, `NUGET_PACKAGES`, `SCONS_CACHE`) |

> **Why no `gh` or `tea`?** Forge CLIs are intentionally kept out of language Dev Containers so platform API tokens stay isolated in the control plane (`workspace-mcp`) or external MCP servers. Perform forge operations (such as creating pull requests or releases) on the host, via the GitHub Web UI, or through the control plane / external MCP server.

## Offscreen Rendering & Visual Verification (`workspace-mcp` `read_image`)

Use `godot --headless` for fast logic/unit tests (GUT / GdUnit4) and `godot-xvfb` for real offscreen frame rendering without a host display or GPU:

```bash
# Default OpenGL3 software rendering (llvmpipe, 1280x720x24)
godot-xvfb --path . res://tests/visual/capture.tscn

# Custom screen resolution or Vulkan software rendering (lavapipe)
GODOT_SCREEN=1920x1080x24 godot-xvfb --path . res://tests/visual/capture.tscn
GODOT_RENDERING_DRIVER=vulkan godot-xvfb --path . res://tests/visual/capture.tscn
```

- **Screenshot format & size**: Save screenshots as standard `PNG` (preferred), `JPEG`, or `WebP` under **5 MiB** (SVG is not supported by `read_image`).
- **Recommended output path**: `.artifacts/screenshots/<case_name>.png` (gitignored in your game repo) so `workspace-mcp` `read_image` can inspect rendered UI frames directly.

## Image Variants & Mirror Pulls

Published to `ghcr.io/hsz1273327/devcontainer-godot` when a GitHub Release with a tag matching `godot<major>.<minor>.<patch>-v<semver>` (e.g. `godot4.7.2-v0.2.0`) is published:

| Variant | Published Tags (example: `godot4.7.2-v0.2.0`) |
| :--- | :--- |
| `standard` (GDScript + GDExtension) | `godot4.7.2-v0.2.0`, `godot4.7`, `latest` |
| `dotnet` (.NET 8 SDK + GodotSharp + GDExtension) | `godot4.7.2-dotnet-v0.2.0`, `godot4.7-dotnet`, `dotnet` |

```bash
# Official GHCR
docker pull ghcr.io/hsz1273327/devcontainer-godot:godot4.7.2-v0.2.0
docker pull ghcr.io/hsz1273327/devcontainer-godot:godot4.7.2-dotnet-v0.2.0

# Mirror registries
docker pull ghcr.nju.edu.cn/hsz1273327/devcontainer-godot:godot4.7.2-v0.2.0
docker pull ghcr.m.daocloud.io/hsz1273327/devcontainer-godot:godot4.7.2-v0.2.0
```

## Build Arguments

| Argument | Default | Description |
| :--- | :--- | :--- |
| `GODOT_VERSION` | `4.7.2` | Godot Engine stable release version |
| `VARIANT` | `standard` | Image variant (`standard` or `dotnet`) |
| `DOTNET_VERSION` | `8.0` | `.NET SDK` base version when `VARIANT=dotnet` |
| `INSTALL_CJK_FONTS` | `true` | Install `fonts-noto-cjk` for Chinese/CJK UI screenshot rendering |
| `BASE_REGISTRY` | `docker.io/library` | Base Debian registry prefix (override for Docker Hub mirrors) |
| `DOTNET_REGISTRY` | `mcr.microsoft.com/dotnet` | `.NET` base registry prefix when `VARIANT=dotnet` |
| `APT_MIRROR` | `""` | Optional Debian APT mirror (e.g. `https://mirrors.tuna.tsinghua.edu.cn/debian`) |
| `PIP_INDEX_URL` | `""` | Optional PyPI mirror for `gdtoolkit` (e.g. `https://pypi.tuna.tsinghua.edu.cn/simple`) |
| `GDTOOLKIT_VERSION` | `4.5.0` | Pinned `gdtoolkit` version |
| `USERNAME` / `USER_UID` / `USER_GID` | `dev` / `1000` / `1000` | Default non-root user configuration |

## Local Build & Smoke Test

```bash
# Standard variant
docker build -t devcontainer-godot:local .

# .NET variant
docker build --build-arg VARIANT=dotnet -t devcontainer-godot:dotnet .

# Build with mirrors
docker build \
  --build-arg BASE_REGISTRY=docker.m.daocloud.io/library \
  --build-arg APT_MIRROR=https://mirrors.tuna.tsinghua.edu.cn/debian \
  --build-arg PIP_INDEX_URL=https://pypi.tuna.tsinghua.edu.cn/simple \
  -t devcontainer-godot:local .

# Run smoke test with fresh named cache volume
docker volume create smoke-godot-cache
docker run --rm \
  -v "$PWD/test:/test:ro" \
  -v smoke-godot-cache:/cache \
  devcontainer-godot:local \
  bash /test/smoke.sh
docker volume rm -f smoke-godot-cache
```

## Integrating with `workspace-mcp` (or Any Godot Repo)

1. Copy [`examples/devcontainer.json`](examples/devcontainer.json) to `.devcontainer/devcontainer.json` in your Godot project.
2. Optionally swap `ghcr.io` to a mirror prefix (such as `ghcr.nju.edu.cn` or `ghcr.m.daocloud.io`) in `"image"`.
3. Start the Dev Container via `workspace-mcp` (`devcontainer_control`) or `devcontainer up --workspace-folder .`.

## Cutting a Release

Create and publish a GitHub Release on the GitHub Web UI with a tag matching `godot<major>.<minor>.<patch>-v<semver>` (for example `godot4.7.2-v0.2.0`), trigger the `Release` workflow manually via `workflow_dispatch`, or run `gh` on the host (not inside the Dev Container):

```bash
# Run on the host (gh is intentionally not preinstalled in the Dev Container)
gh release create godot4.7.2-v0.2.0 --title "godot4.7.2-v0.2.0" --generate-notes
```

---

## 简体中文

面向 [`hsz1273327/workspace-mcp`](https://github.com/hsz1273327/workspace-mcp)、VS Code Dev Containers 与 `devcontainer` CLI 的多架构（`linux/amd64`、`linux/arm64`）Godot Dev Container 基础镜像，提供 **GDScript 标准版（`standard`）** 与 **`.NET / C#` 变体（`dotnet`）**，内置 **Xvfb + Mesa（`llvmpipe` / `lavapipe`）无头离屏渲染与截屏封装**、`gdtoolkit` 及完整 C/C++ GDExtension 构建工具链。

### 核心特性与预装工具

| 类别 | 组件 / 工具 | 默认版本与说明 |
| :--- | :--- | :--- |
| **Godot 引擎** | `godot`、`godot4`、`godot-xvfb` | `4.7.2-stable`（`ARG GODOT_VERSION=4.7.2`，支持 `VARIANT=standard\|dotnet`） |
| **无头离屏渲染** | `xvfb-run`、Mesa `llvmpipe`（OpenGL3）与 `lavapipe`（Vulkan） | `/usr/local/bin/godot-xvfb` 封装，支持无宿主机 GPU 真实渲染出图 |
| **字体支持** | `fontconfig`、`fonts-dejavu-core`、`fonts-noto-cjk` | 保障英文与中文 UI 截屏不出现缺字方块 |
| **GDScript 工具链** | `gdlint`、`gdformat`、`gdparse`、`gdradon` | `gdtoolkit 4.5.0`（独立安装于 `/opt/gdtoolkit`，软链至 `/usr/local/bin`） |
| **C/C++ GDExtension** | `gcc`、`g++`、`scons`、`cmake`、`ninja`、`make`、`pkg-config` | 开箱支持 `godot-cpp` 与原生 C/C++ 性能优化扩展编译 |
| **.NET 变体（可选）** | `.NET SDK 8.0` + `GodotSharp` | 当 `VARIANT=dotnet` 时内置（对应标签 `godot4.7.2-dotnet-v0.2.0`） |
| **本地 Git** | `git`、`openssh-client` | 已预置全局 `safe.directory '*'` |
| **检索与脚本工具** | `ripgrep`（`rg`）、`fd`、`jq`、`curl`、`unzip`、`bash` | 满足代码搜索、接口调试与脚本自动化需求 |
| **用户与缓存隔离** | 非 root 用户 `dev`（`1000:1000`），免密 `sudo` | 统一可写缓存目录 `/cache`（`XDG_*`、`NUGET_PACKAGES`、`SCONS_CACHE`） |

> **关于不包含 `gh` / `tea`**：本镜像定位为纯粹的本地开发/编译/测试沙箱，不包含代码托管平台 CLI，以便将平台 Token 与远端仓库操作统一收敛在控制面（`workspace-mcp`）或外部 MCP 中。涉及 PR、Release 等托管平台操作请在宿主机、GitHub 网页端或控制面/外部 MCP 中执行。

### 无头离屏渲染与视觉验收（对接 `workspace-mcp` `read_image`）

逻辑/单元测试（GUT / GdUnit4）可使用 `godot --headless`，需要真实渲染 UI/Shader 画面时使用 `godot-xvfb`：

```bash
# 默认 OpenGL3 软件渲染（llvmpipe，1280x720x24）
godot-xvfb --path . res://tests/visual/capture.tscn

# 自定义分辨率或切换 Vulkan 软件渲染（lavapipe）
GODOT_SCREEN=1920x1080x24 godot-xvfb --path . res://tests/visual/capture.tscn
GODOT_RENDERING_DRIVER=vulkan godot-xvfb --path . res://tests/visual/capture.tscn
```

- **截图格式与体积**：保存为标准 `PNG`（优先）、`JPEG` 或 `WebP`，单张控制在 **5 MiB 以内**（`read_image` 不支持 SVG）。
- **推荐落盘路径**：项目根目录 `.artifacts/screenshots/<case_name>.png`（由业务项目 `.gitignore` 忽略），方便模型直接通过 `read_image` 查看。

### 镜像变体与镜像源拉取

在 GitHub 发布标签格式为 `godot<major>.<minor>.<patch>-v<semver>`（如 `godot4.7.2-v0.2.0`）的 Release 后，GitHub Actions 会自动对两个变体执行冒烟验证并推送多架构镜像到 `ghcr.io/hsz1273327/devcontainer-godot`：

| 变体 | 推送标签示例（以 `godot4.7.2-v0.2.0` 为例） |
| :--- | :--- |
| `standard`（GDScript + GDExtension） | `godot4.7.2-v0.2.0`、`godot4.7`、`latest` |
| `dotnet`（.NET 8 SDK + GodotSharp + GDExtension） | `godot4.7.2-dotnet-v0.2.0`、`godot4.7-dotnet`、`dotnet` |

```bash
# 官方 GHCR
docker pull ghcr.io/hsz1273327/devcontainer-godot:godot4.7.2-v0.2.0
docker pull ghcr.io/hsz1273327/devcontainer-godot:godot4.7.2-dotnet-v0.2.0

# 镜像源加速
docker pull ghcr.nju.edu.cn/hsz1273327/devcontainer-godot:godot4.7.2-v0.2.0
docker pull ghcr.m.daocloud.io/hsz1273327/devcontainer-godot:godot4.7.2-v0.2.0
```

### 构建参数说明

| 参数 | 默认值 | 说明 |
| :--- | :--- | :--- |
| `GODOT_VERSION` | `4.7.2` | Godot Engine 稳定版版本号 |
| `VARIANT` | `standard` | 镜像变体（`standard` 或 `dotnet`） |
| `DOTNET_VERSION` | `8.0` | `VARIANT=dotnet` 时使用的 `.NET SDK` 基础版本 |
| `INSTALL_CJK_FONTS` | `true` | 是否预装 `fonts-noto-cjk` 以支持中文 UI 截屏 |
| `BASE_REGISTRY` | `docker.io/library` | Debian 基础镜像仓库前缀 |
| `DOTNET_REGISTRY` | `mcr.microsoft.com/dotnet` | `VARIANT=dotnet` 时使用的 `.NET` 基础镜像前缀 |
| `APT_MIRROR` | `""` | 可选 Debian APT 镜像源（如 `https://mirrors.tuna.tsinghua.edu.cn/debian`） |
| `PIP_INDEX_URL` | `""` | 可选 `gdtoolkit` PyPI 镜像源（如 `https://pypi.tuna.tsinghua.edu.cn/simple`） |
| `GDTOOLKIT_VERSION` | `4.5.0` | 锁定的 `gdtoolkit` 版本 |
| `USERNAME` / `USER_UID` / `USER_GID` | `dev` / `1000` / `1000` | 默认非 root 用户配置 |

### 本地构建与冒烟测试

```bash
# 标准版构建
docker build -t devcontainer-godot:local .

# .NET 版构建
docker build --build-arg VARIANT=dotnet -t devcontainer-godot:dotnet .

# 使用镜像源构建
docker build \
  --build-arg BASE_REGISTRY=docker.m.daocloud.io/library \
  --build-arg APT_MIRROR=https://mirrors.tuna.tsinghua.edu.cn/debian \
  --build-arg PIP_INDEX_URL=https://pypi.tuna.tsinghua.edu.cn/simple \
  -t devcontainer-godot:local .

# 挂载全新空命名卷运行冒烟测试
docker volume create smoke-godot-cache
docker run --rm \
  -v "$PWD/test:/test:ro" \
  -v smoke-godot-cache:/cache \
  devcontainer-godot:local \
  bash /test/smoke.sh
docker volume rm -f smoke-godot-cache
```

### 在 `workspace-mcp` 中接入 `.devcontainer/devcontainer.json`

1. 将 [`examples/devcontainer.json`](examples/devcontainer.json) 复制到 Godot 项目的 `.devcontainer/devcontainer.json`。
2. 如宿主机使用镜像加速，可将 `"image"` 中的 `ghcr.io` 替换为 `ghcr.nju.edu.cn` 或 `ghcr.m.daocloud.io`。
3. 通过 `workspace-mcp` 的 `devcontainer_control` 或 `devcontainer up --workspace-folder .` 启动容器。

### 发布新版本

在 GitHub 网页端创建并发布标签格式为 `godot<major>.<minor>.<patch>-v<semver>`（如 `godot4.7.2-v0.2.0`）的 Release、通过 `workflow_dispatch` 手动触发 `Release` 工作流，或在宿主机使用 `gh` 执行（Dev Container 镜像内不含 `gh`）：

```bash
# 在宿主机执行（Dev Container 镜像内故意不预装 gh）
gh release create godot4.7.2-v0.2.0 --title "godot4.7.2-v0.2.0" --generate-notes
```
