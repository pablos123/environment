#!/usr/bin/env bash

set -Eeuo pipefail
shopt -s inherit_errexit

source "${HOME}/environment/lib/helpers.bash"

require_commands curl bash

declare -r OPENCODE_INSTALL_URL="https://opencode.ai/v2/install"
declare -r OPENCODE_VERSION_URL="https://opencode.ai/update/api/latest/cli/npm"
declare -r OPENCODE_BIN_DIR="${HOME}/.opencode/bin"
declare -r OPENCODE_BIN="${OPENCODE_BIN_DIR}/opencode"

function latest_version {
    local metadata
    metadata="$(curl --fail --no-progress-meter --location "${OPENCODE_VERSION_URL}" || true)"

    if [[ "${metadata}" =~ \"version\":\"([^\"]+)\" ]]; then
        echo "${BASH_REMATCH[1]}"
    else
        return 1
    fi
}

function installed_version {
    [[ -x "${OPENCODE_BIN}" ]] || return 1

    local version
    version="$("${OPENCODE_BIN}" --version)"
    version="${version##* }"
    echo "${version#v}"
}

function main {
    local force
    force="$(parse_force_flag "${1:-}")"

    log "Checking OpenCode version"

    local latest
    latest="$(latest_version || true)"
    if [[ -z "${latest}" ]]; then
        warn "Could not determine latest OpenCode version, skipping"
        return 0
    fi

    local current=""
    if [[ -x "${OPENCODE_BIN}" ]]; then
        current="$(installed_version)"
    fi

    if [[ "${force}" == "false" && "${current}" == "${latest}" ]]; then
        log "OpenCode v${latest} already at latest version, skipping (use --force to reinstall)"
        return 0
    fi

    log "Installing OpenCode v${latest}"
    # PATH comes from dotfiles/home/.bash_profile, so keep the upstream
    # installer from appending to shell config files that get re-stowed.
    curl --fail --no-progress-meter --location "${OPENCODE_INSTALL_URL}" |
        bash -s -- --no-modify-path &>/dev/null

    log "Verifying OpenCode installation"
    [[ -x "${OPENCODE_BIN}" ]] || die "opencode not found after installation"
}

main "$@"
