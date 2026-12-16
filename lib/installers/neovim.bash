#!/usr/bin/env bash

set -Eeuo pipefail
shopt -s inherit_errexit

source "${HOME}/environment/lib/helpers.bash"

require_commands curl jq sha256sum sudo tar

declare -r NEOVIM_RELEASE_URL="https://api.github.com/repos/neovim/neovim/releases/tags/nightly"
declare -r NEOVIM_ASSET="nvim-linux-x86_64.tar.gz"
declare -r NEOVIM_PREFIX="/usr/local"
declare -r NEOVIM_BIN="${NEOVIM_PREFIX}/bin/nvim"

declare TMP_DIR=""

function cleanup {
    if [[ -n "${TMP_DIR}" ]]; then
        rm --recursive --force "${TMP_DIR}"
    fi
}

function installed_version {
    [[ -x "${NEOVIM_BIN}" ]] || return 0
    "${NEOVIM_BIN}" --version | sed --quiet '1s/^NVIM //p'
}

function main {
    local force
    force="$(parse_force_flag "${1:-}")"

    log "Checking Neovim version"

    local release
    release="$(curl --fail --no-progress-meter --location "${NEOVIM_RELEASE_URL}" || true)"
    if [[ -z "${release}" ]]; then
        warn "Could not determine latest Neovim nightly, skipping"
        return 0
    fi

    local latest url digest
    latest="$(jq --raw-output '.body | capture("NVIM (?<version>\\S+)").version' <<<"${release}")"
    url="$(jq --raw-output --arg name "${NEOVIM_ASSET}" '.assets[] | select(.name == $name).browser_download_url' <<<"${release}")"
    digest="$(jq --raw-output --arg name "${NEOVIM_ASSET}" '.assets[] | select(.name == $name).digest' <<<"${release}")"
    [[ -n "${latest}" && -n "${url}" && "${digest}" == sha256:* ]] || die "unexpected Neovim nightly release metadata"

    local installed
    installed="$(installed_version)"
    if [[ "${force}" == "false" && "${installed}" == "${latest}" ]]; then
        log "Neovim ${latest} already at latest version, skipping (use --force to reinstall)"
        return 0
    fi

    log "Downloading Neovim ${latest}"
    TMP_DIR="$(mktemp --directory)"
    local tarball="${TMP_DIR}/${NEOVIM_ASSET}"
    curl --fail --no-progress-meter --location --output "${tarball}" "${url}"
    sha256sum --check --status <<<"${digest#sha256:}  ${tarball}" || die "Neovim checksum mismatch"

    log "Installing Neovim ${latest}"
    # Remove the old runtime and parsers so files dropped upstream don't linger
    sudo rm --recursive --force "${NEOVIM_PREFIX}/share/nvim/runtime" "${NEOVIM_PREFIX}/lib/nvim"
    sudo tar --extract --gzip --file "${tarball}" --directory "${NEOVIM_PREFIX}" \
        --strip-components 1 --no-same-owner --no-overwrite-dir

    log "Verifying Neovim installation"
    installed="$(installed_version)"
    [[ "${installed}" == "${latest}" ]] || die "expected Neovim ${latest}, found ${installed:-none}"
}

main "$@"
