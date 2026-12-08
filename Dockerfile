# syntax=docker/dockerfile:1.7

ARG BASE_REGISTRY=docker.io/library
ARG DOTNET_REGISTRY=mcr.microsoft.com/dotnet
ARG DOTNET_VERSION=8.0
ARG VARIANT=standard

FROM ${BASE_REGISTRY}/debian:bookworm-slim AS base-standard
FROM ${DOTNET_REGISTRY}/sdk:${DOTNET_VERSION}-bookworm-slim AS base-dotnet

FROM base-${VARIANT} AS final

LABEL org.opencontainers.image.source="https://github.com/hsz1273327/devcontainer-godot" \
      org.opencontainers.image.description="Multi-arch Godot Dev Container images (GDScript & .NET variants) with offscreen Xvfb/Mesa rendering, gdtoolkit, and C/C++ GDExtension toolchain for VS Code and workspace-mcp." \
      org.opencontainers.image.licenses="MIT"

ARG TARGETARCH
ARG VARIANT=standard
ARG APT_MIRROR=""
ARG PIP_INDEX_URL=""
ARG INSTALL_CJK_FONTS=true
ARG GODOT_VERSION=4.7.2
ARG GDTOOLKIT_VERSION=4.5.0
ARG USERNAME=dev
ARG USER_UID=1000
ARG USER_GID=1000

# Layer 1: Core utilities, Xvfb + Mesa software rendering (llvmpipe/lavapipe), fonts, and C/C++ GDExtension toolchain
# Forge CLIs (gh, tea) are intentionally omitted so platform tokens stay in the control plane / MCP.
RUN set -eux; \
    if [ -n "${APT_MIRROR}" ]; then \
        if [ -f /etc/apt/sources.list.d/debian.sources ]; then \
            sed -i "s|http://deb.debian.org|${APT_MIRROR}|g; s|https://deb.debian.org|${APT_MIRROR}|g" /etc/apt/sources.list.d/debian.sources; \
        elif [ -f /etc/apt/sources.list ]; then \
            sed -i "s|http://deb.debian.org|${APT_MIRROR}|g; s|https://deb.debian.org|${APT_MIRROR}|g" /etc/apt/sources.list; \
        fi; \
    fi; \
    apt-get update; \
    CJK_PKGS=""; \
    if [ "${INSTALL_CJK_FONTS}" = "true" ]; then \
        CJK_PKGS="fonts-noto-cjk"; \
    fi; \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        bash \
        ca-certificates \
        cmake \
        curl \
        fd-find \
        fontconfig \
        fonts-dejavu-core \
        ${CJK_PKGS} \
        g++ \
        gcc \
        git \
        jq \
        libegl1 \
        libfontconfig1 \
        libgl1 \
        libgl1-mesa-dri \
        libgles2 \
        libvulkan1 \
        libxcursor1 \
        libxi6 \
        libxinerama1 \
        libxrandr2 \
        make \
        mesa-utils \
        mesa-vulkan-drivers \
        ninja-build \
        openssh-client \
        pkg-config \
        python3 \
        python3-pip \
        python3-venv \
        ripgrep \
        scons \
        sudo \
        unzip \
        xauth \
        xvfb; \
    fc-cache -f || true; \
    ln -sf /usr/bin/fdfind /usr/local/bin/fd; \
    rm -rf /var/lib/apt/lists/*

# Layer 2: GDScript toolkit (gdlint, gdformat, gdparse, gdradon) in /opt/gdtoolkit -> /usr/local/bin
RUN set -eux; \
    python3 -m venv /opt/gdtoolkit; \
    PIP_ARGS=""; \
    if [ -n "${PIP_INDEX_URL}" ]; then \
        PIP_ARGS="-i ${PIP_INDEX_URL}"; \
    fi; \
    /opt/gdtoolkit/bin/pip install --no-cache-dir ${PIP_ARGS} "gdtoolkit==${GDTOOLKIT_VERSION}"; \
    for bin in gdlint gdformat gdparse gdradon; do \
        ln -sf "/opt/gdtoolkit/bin/${bin}" "/usr/local/bin/${bin}"; \
    done

# Layer 3: Godot Engine (standard or dotnet/mono variant) installed into /opt/godot -> /usr/local/bin
RUN set -eux; \
    case "${TARGETARCH}" in \
        amd64) GODOT_ARCH="x86_64" ;; \
        arm64) GODOT_ARCH="arm64" ;; \
        *) echo "Unsupported TARGETARCH: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    mkdir -p /opt/godot /tmp/godot; \
    if [ "${VARIANT}" = "dotnet" ]; then \
        ARCHIVE="Godot_v${GODOT_VERSION}-stable_mono_linux_${GODOT_ARCH}.zip"; \
        BIN_NAME="Godot_v${GODOT_VERSION}-stable_mono_linux.${GODOT_ARCH}"; \
        curl -fsSL "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/${ARCHIVE}" -o /tmp/godot.zip; \
        unzip -q /tmp/godot.zip -d /tmp/godot; \
        cp -a "/tmp/godot/Godot_v${GODOT_VERSION}-stable_mono_linux_${GODOT_ARCH}/." /opt/godot/; \
    elif [ "${VARIANT}" = "standard" ]; then \
        ARCHIVE="Godot_v${GODOT_VERSION}-stable_linux.${GODOT_ARCH}.zip"; \
        BIN_NAME="Godot_v${GODOT_VERSION}-stable_linux.${GODOT_ARCH}"; \
        curl -fsSL "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/${ARCHIVE}" -o /tmp/godot.zip; \
        unzip -q /tmp/godot.zip -d /tmp/godot; \
        mv "/tmp/godot/${BIN_NAME}" "/opt/godot/${BIN_NAME}"; \
    else \
        echo "Unsupported VARIANT: ${VARIANT} (expected 'standard' or 'dotnet')" >&2; \
        exit 1; \
    fi; \
    chmod 0755 "/opt/godot/${BIN_NAME}"; \
    ln -sf "/opt/godot/${BIN_NAME}" /usr/local/bin/godot; \
    ln -sf "/opt/godot/${BIN_NAME}" /usr/local/bin/godot4; \
    rm -rf /tmp/godot /tmp/godot.zip

COPY --chmod=0755 bin/godot-xvfb /usr/local/bin/godot-xvfb

# Layer 4: Non-root user, writable cache directories, and git safe.directory
ENV GODOT_VARIANT=${VARIANT} \
    XDG_CACHE_HOME=/cache/xdg \
    XDG_DATA_HOME=/cache/xdg-data \
    XDG_CONFIG_HOME=/cache/xdg-config \
    NUGET_PACKAGES=/cache/nuget \
    SCONS_CACHE=/cache/scons \
    PATH=/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

RUN set -eux; \
    groupadd --gid "${USER_GID}" "${USERNAME}"; \
    useradd --uid "${USER_UID}" --gid "${USER_GID}" -m -s /bin/bash "${USERNAME}"; \
    echo "${USERNAME} ALL=(root) NOPASSWD:ALL" > "/etc/sudoers.d/${USERNAME}"; \
    chmod 0440 "/etc/sudoers.d/${USERNAME}"; \
    mkdir -p /cache/xdg /cache/xdg-data /cache/xdg-config /cache/nuget /cache/scons /workspaces; \
    chown -R "${USER_UID}:${USER_GID}" /cache /workspaces

USER ${USERNAME}

RUN git config --global --add safe.directory '*'

WORKDIR /workspaces

CMD ["bash"]
