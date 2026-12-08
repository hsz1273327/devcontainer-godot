# devcontainer-template

[![Verify Image](https://github.com/hsz1273327/devcontainer-template/actions/workflows/verify.yml/badge.svg)](https://github.com/hsz1273327/devcontainer-template/actions/workflows/verify.yml)
[![Release](https://github.com/hsz1273327/devcontainer-template/actions/workflows/release.yml/badge.svg)](https://github.com/hsz1273327/devcontainer-template/actions/workflows/release.yml)

**English** | [简体中文](#简体中文)

GitHub Template Repository for standardized, lightweight, reproducible multi-architecture (`linux/amd64`, `linux/arm64`) Dev Container base images designed for [`hsz1273327/workspace-mcp`](https://github.com/hsz1273327/workspace-mcp), VS Code Dev Containers, and `devcontainer` CLI.

---

## Built-in Design Conventions

- **Non-root default user**: `dev` (`1000:1000`) with passwordless `sudo`, pre-chowned `/cache` and `/workspaces`, and global `git safe.directory '*'`.
- **Tool path isolation**: Language/dev binaries go into `/usr/local/bin` so mounting named cache volumes never shadows preinstalled tools.
- **No forge CLIs (`gh` / `tea`)**: Keep language Dev Containers focused on local coding, building, testing, and debugging; keep platform API tokens isolated in the control plane (`workspace-mcp`) or external MCP servers.
- **Configurable mirrors & zero hardcoded secrets**: Supports `BASE_REGISTRY`, `APT_MIRROR`, and runtime proxy forwarding (`remoteEnv`) with zero credentials baked into the image.
- **Two-layer smoke testing**: `test/smoke.sh` verifies common container invariants (UID, sudo, cache permissions, common CLIs, `safe.directory`), and automatically invokes `test/smoke-lang.sh` for runtime-specific checks.
- **Release-driven multi-arch publishing**: Publishing a GitHub Release tagged `<runtime><version>-v<semver>` (e.g. `go1.25-v0.1.0`, `node22-v0.1.0`, `godot4.4-v0.1.0`) runs smoke tests and publishes `<full-tag>`, `<runtime><version>`, and `latest` to GHCR.

## How to Create a New `devcontainer-*` Repository

1. Click **Use this template → Create a new repository** on GitHub (e.g. `devcontainer-node-electron` or `devcontainer-godot4`).
2. Clone the new repo and run the helper script to replace template placeholders:

   ```bash
   bash scripts/init.sh --repo devcontainer-node-electron --tag node22-v0.1.0 --delete-self
   ```

3. Customize the 4 language-specific files:
   - `Dockerfile`: Swap the base image, add pinned language tools into `/usr/local/bin`, and define cache directories under `/cache`.
   - `test/smoke-lang.sh`: Add runtime version checks and a minimal build/test smoke check.
   - `examples/devcontainer.json`: Update cache volume mounts, runtime env vars, and VS Code extensions.
   - `.github/workflows/verify.yml` & `release.yml`: Adjust `PLATFORMS`, `RUNTIME_BUILD_ARG`, and cache volume mounts if needed.
4. Push to `main` to confirm `Verify Image` passes, then publish a GitHub Release to push multi-arch images to GHCR.

## Local Build & Smoke Test

```bash
# Standard build
docker build -t devcontainer-template:local .

# Build with registry & APT mirrors
docker build \
  --build-arg BASE_REGISTRY=docker.m.daocloud.io/library \
  --build-arg APT_MIRROR=https://mirrors.tuna.tsinghua.edu.cn/debian \
  -t devcontainer-template:local .

# Smoke test with an empty named cache volume
docker volume create smoke-cache
docker run --rm \
  -v "$PWD/test:/test:ro" \
  -v smoke-cache:/cache \
  devcontainer-template:local \
  bash /test/smoke.sh
docker volume rm -f smoke-cache
```

## Mirror Pull Examples

```bash
# Official GHCR
docker pull ghcr.io/hsz1273327/devcontainer-template:debian12-v0.1.0

# Mirror registries
docker pull ghcr.nju.edu.cn/hsz1273327/devcontainer-template:debian12-v0.1.0
docker pull ghcr.m.daocloud.io/hsz1273327/devcontainer-template:debian12-v0.1.0
```

---

## 简体中文

面向 [`hsz1273327/workspace-mcp`](https://github.com/hsz1273327/workspace-mcp)、VS Code Dev Containers 与 `devcontainer` CLI 的多架构（`linux/amd64`、`linux/arm64`）Dev Container 基础镜像 GitHub 模板仓库。

### 内置工程约定

- **非 root 默认用户**：内置 `dev`（`1000:1000`）与免密 `sudo`，预置可写 `/cache` 与 `/workspaces` 目录以及全局 `git safe.directory '*'`。
- **工具路径隔离**：所有预装开发工具统一安装到 `/usr/local/bin`，避免挂载命名缓存卷时覆盖预装二进制。
- **不含平台 CLI（`gh` / `tea`）**：语言 Dev Container 专注本地编码、编译、测试与调试；代码托管平台 Token 与远端仓库操作统一收敛在控制面（`workspace-mcp`）或外部 MCP 中。
- **镜像源可配、零硬编码凭据**：构建期支持 `BASE_REGISTRY`、`APT_MIRROR`，运行期通过 `remoteEnv` 透传代理变量，镜像内不写入任何凭据。
- **两层冒烟测试**：`test/smoke.sh` 负责通用校验（UID、`sudo`、缓存目录可写、通用 CLI、`safe.directory`），并自动调用 `test/smoke-lang.sh` 执行语言专属验证。
- **Release 驱动多架构发布**：发布标签格式为 `<runtime><version>-v<semver>`（如 `go1.25-v0.1.0`、`node22-v0.1.0`、`godot4.4-v0.1.0`）的 GitHub Release 后，自动执行冒烟验证并推送 `<full-tag>`、`<runtime><version>`、`latest` 到 GHCR。

### 基于模板新建 `devcontainer-*` 仓库

1. 在 GitHub 点击 **Use this template → Create a new repository**（如 `devcontainer-node-electron` 或 `devcontainer-godot4`）。
2. 克隆新仓库并运行初始化脚本批量替换占位符：

   ```bash
   bash scripts/init.sh --repo devcontainer-node-electron --tag node22-v0.1.0 --delete-self
   ```

3. 按目标语言修改 4 处文件：
   - `Dockerfile`：替换基础镜像、将锁定版本的语言工具安装到 `/usr/local/bin`，并配置独立缓存目录。
   - `test/smoke-lang.sh`：补充运行时版本检查与最小工程编译/测试验证。
   - `examples/devcontainer.json`：调整缓存命名卷挂载、环境变量与 VS Code 推荐扩展。
   - `.github/workflows/verify.yml` 与 `release.yml`：按需调整 `PLATFORMS`、`RUNTIME_BUILD_ARG` 及测试缓存卷。
4. 推送到 `main` 确认 `Verify Image` 通过，再发布 GitHub Release 触发多架构镜像推送。

### 本地构建与冒烟测试

```bash
# 默认构建
docker build -t devcontainer-template:local .

# 使用镜像源构建
docker build \
  --build-arg BASE_REGISTRY=docker.m.daocloud.io/library \
  --build-arg APT_MIRROR=https://mirrors.tuna.tsinghua.edu.cn/debian \
  -t devcontainer-template:local .

# 挂载全新空命名卷运行冒烟测试
docker volume create smoke-cache
docker run --rm \
  -v "$PWD/test:/test:ro" \
  -v smoke-cache:/cache \
  devcontainer-template:local \
  bash /test/smoke.sh
docker volume rm -f smoke-cache
```

### 镜像拉取示例

```bash
# 官方 GHCR
docker pull ghcr.io/hsz1273327/devcontainer-template:debian12-v0.1.0

# 镜像源加速
docker pull ghcr.nju.edu.cn/hsz1273327/devcontainer-template:debian12-v0.1.0
docker pull ghcr.m.daocloud.io/hsz1273327/devcontainer-template:debian12-v0.1.0
```
