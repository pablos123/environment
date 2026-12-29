#!/usr/bin/env bash

set -Eeuo pipefail
shopt -s inherit_errexit

source "${HOME}/environment/lib/helpers.bash"

require_commands git sudo apt

# The newest pair that builds against Debian 13's wlroots 0.18.
declare -r SWAYFX_VERSION="0.5.1"
declare -r SCENEFX_VERSION="0.3"

declare -r SWAYFX_REPO_URL="https://github.com/WillPower3309/swayfx.git"
declare -r SCENEFX_REPO_URL="https://github.com/wlrfx/scenefx.git"
declare -r SWAYFX_DIR="${HOME}/.base_repos/swayfx"
declare -r SWAYFX_PREFIX="${HOME}/.local/opt/swayfx"
declare -r SWAYFX_BIN="${SWAYFX_PREFIX}/bin/sway"

declare -ra DEPENDENCIES=(
    meson
    ninja-build
    pkgconf
    wayland-protocols
    libcairo2-dev
    libdrm-dev
    libegl-dev
    libevdev-dev
    libgbm-dev
    libgdk-pixbuf-2.0-dev
    libgles-dev
    libinput-dev
    libjson-c-dev
    libpango1.0-dev
    libpcre2-dev
    libpixman-1-dev
    libsystemd-dev
    libudev-dev
    libwayland-dev
    libwlroots-0.18-dev
    libxcb-icccm4-dev
    libxcb1-dev
    libxkbcommon-dev
)

function is_installed {
    [[ -x "${SWAYFX_BIN}" ]] || return 1

    local version
    version="$("${SWAYFX_BIN}" --version)"
    [[ "${version}" == *"${SWAYFX_VERSION}"* ]]
}

function clone_tag {
    local repo_url="$1"
    local tag="$2"
    local target_dir="$3"

    git -c advice.detachedHead=false clone --quiet --depth 1 \
        --branch "${tag}" "${repo_url}" "${target_dir}"
}

function build_swayfx {
    local build_dir="${SWAYFX_DIR}/build"

    meson setup "${build_dir}" "${SWAYFX_DIR}" \
        --prefix "${SWAYFX_PREFIX}" \
        --buildtype release \
        --wrap-mode nodownload \
        --force-fallback-for scenefx \
        -Dwerror=false \
        -Dman-pages=disabled \
        -Dscenefx:default_library=static \
        -Dscenefx:examples=false
    meson compile -C "${build_dir}"

    rm --recursive --force "${SWAYFX_PREFIX}"
    meson install -C "${build_dir}" --skip-subprojects
}

function main {
    local force
    force="$(parse_force_flag "${1:-}")"

    log "Checking SwayFX version"

    if [[ "${force}" == "false" ]] && is_installed; then
        log "SwayFX ${SWAYFX_VERSION} already installed, skipping (use --force to reinstall)"
        return 0
    fi

    log "Installing SwayFX dependencies"
    sudo apt install --yes "${DEPENDENCIES[@]}" >/dev/null

    log "Cloning SwayFX ${SWAYFX_VERSION} and SceneFX ${SCENEFX_VERSION}"
    rm --recursive --force "${SWAYFX_DIR}"
    clone_tag "${SWAYFX_REPO_URL}" "${SWAYFX_VERSION}" "${SWAYFX_DIR}"
    clone_tag "${SCENEFX_REPO_URL}" "${SCENEFX_VERSION}" "${SWAYFX_DIR}/subprojects/scenefx"

    log "Building SwayFX from source"
    build_swayfx >/dev/null

    log "Verifying SwayFX installation"
    is_installed || die "SwayFX ${SWAYFX_VERSION} not found after installation"
}

main "$@"
