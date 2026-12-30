#!/usr/bin/env bash

set -Eeuo pipefail
shopt -s inherit_errexit

source "${HOME}/environment/lib/helpers.bash"

require_commands curl gpg sudo apt

declare -r THEME_POLICY="/etc/opt/chrome/policies/managed/theme.json"

function main {
    if [[ ! -f "/usr/share/keyrings/google-chrome.gpg" ]]; then
        log "Setting up Google Chrome repository"
        curl --fail --no-progress-meter --location \
            'https://dl-ssl.google.com/linux/linux_signing_key.pub' |
            sudo gpg --yes --dearmor \
                --output /usr/share/keyrings/google-chrome.gpg
    fi

    if [[ ! -f "/etc/apt/sources.list.d/google-chrome.list" ]]; then
        sudo tee /etc/apt/sources.list.d/google-chrome.list >/dev/null \
            <<<'deb [signed-by=/usr/share/keyrings/google-chrome.gpg arch=amd64] http://dl.google.com/linux/chrome/deb/ stable main'
    fi

    sudo apt update >/dev/null

    log "Installing Google Chrome"
    sudo apt install --yes \
        google-chrome-stable \
        xdg-utils \
        fonts-noto-color-emoji \
        >/dev/null

    log "Verifying Google Chrome installation"
    command -v google-chrome-stable >/dev/null || die "google-chrome-stable not found after installation"

    if [[ ! -f "${THEME_POLICY}" ]]; then
        log "Creating the Google Chrome theme policy"
        sudo mkdir --parents "${THEME_POLICY%/*}"
        sudo install --owner="${USER}" --mode=644 /dev/null "${THEME_POLICY}"
    fi

    if command -v xdg-settings >/dev/null; then
        log "Setting default browser"
        xdg-settings set default-web-browser 'google-chrome.desktop' || true
    fi
}

main "$@"
