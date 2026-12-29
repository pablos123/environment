#!/usr/bin/env bash

set -Eeuo pipefail
shopt -s inherit_errexit

source "${HOME}/environment/lib/helpers.bash"

require_commands curl sudo apt dpkg

declare -r NOCTALIA_REPO_URL="https://pkg.noctalia.dev/deb"
declare -r NOCTALIA_KEYRING="/usr/share/keyrings/nickh-archive-keyring.gpg"
declare -r NOCTALIA_SOURCES="/etc/apt/sources.list.d/noctalia-trixie.sources"

declare TMP_DIR=""

function cleanup {
    if [[ -n "${TMP_DIR}" ]]; then
        rm --recursive --force "${TMP_DIR}"
    fi
}

function main {
    if [[ ! -f "${NOCTALIA_KEYRING}" ]]; then
        log "Installing the Noctalia repository keyring"
        TMP_DIR="$(mktemp --directory)"
        local keyring_package="${TMP_DIR}/nickh-archive-keyring.deb"
        curl --fail --no-progress-meter --location \
            --output "${keyring_package}" \
            "${NOCTALIA_REPO_URL}/nickh-archive-keyring.deb"
        sudo dpkg --install "${keyring_package}" >/dev/null
    fi

    if [[ ! -f "${NOCTALIA_SOURCES}" ]]; then
        log "Setting up the Noctalia repository"
        curl --fail --no-progress-meter --location \
            "${NOCTALIA_REPO_URL}/noctalia-trixie.sources" |
            sudo tee "${NOCTALIA_SOURCES}" >/dev/null
    fi

    sudo apt update >/dev/null

    log "Installing Noctalia and Luciole"
    sudo apt install --yes noctalia luciole >/dev/null
    xdg-mime default dev.noctalia.luciole.desktop inode/directory

    log "Verifying Noctalia installation"
    command -v noctalia >/dev/null || die "noctalia not found after installation"
    command -v luciole >/dev/null || die "luciole not found after installation"
}

main "$@"
