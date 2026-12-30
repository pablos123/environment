#!/usr/bin/env bash

set -Eeuo pipefail
shopt -s inherit_errexit

source "${HOME}/environment/lib/helpers.bash"

require_commands curl tar

# v6.4 and later need GTK 4.20; Debian 13 has 4.18.
declare -r VERSION="v6.3"
declare -r THEMES_DIR="${HOME}/.local/share/themes"
declare -r VERSION_FILE="${THEMES_DIR}/.adw-gtk3-version"

function main {
    if [[ -f "${VERSION_FILE}" && "$(<"${VERSION_FILE}")" == "${VERSION}" ]]; then
        log "adw-gtk3 ${VERSION} already installed, skipping"
        return 0
    fi

    log "Installing adw-gtk3 ${VERSION}"

    local archive_path="${THEMES_DIR}/adw-gtk3.tar.xz"

    mkdir --parents "${THEMES_DIR}"
    curl --fail --no-progress-meter --location \
        "https://github.com/lassekongo83/adw-gtk3/releases/download/${VERSION}/adw-gtk3${VERSION}.tar.xz" \
        --output "${archive_path}"

    rm --recursive --force "${THEMES_DIR}"/adw-gtk3{,-dark}
    tar --extract --file "${archive_path}" --directory "${THEMES_DIR}"
    rm --force "${archive_path}"

    echo "${VERSION}" >"${VERSION_FILE}"
}

main "$@"
