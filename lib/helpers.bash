#!/usr/bin/env bash

set -Eeuo pipefail
shopt -s inherit_errexit

function log {
    printf '\033[1;32m==>\033[0m %s\n' "${1:-}" >&2
}

function warn {
    printf '\033[1;33m[WARN]\033[0m %s\n' "${1:-}" >&2
}

function die {
    printf '\033[1;31m[ERROR]\033[0m %s\n' "${1:-}" >&2
    exit 1
}

function confirm {
    local prompt="${1:-Are you sure?}"
    if [[ ! -t 0 ]]; then
        die "confirmation required but no interactive terminal: ${prompt}"
    fi
    local reply
    read -r -p "${prompt} [y/N] " reply
    [[ "${reply}" =~ ^[Yy]$ ]]
}

function require_commands {
    local -a missing=()
    local cmd
    for cmd in "$@"; do
        if ! command -v "${cmd}" >/dev/null; then
            missing+=("${cmd}")
        fi
    done

    ((${#missing[@]} == 0)) || die "missing commands: ${missing[*]}"
}

ORIGINAL_PWD="${ORIGINAL_PWD:-${PWD}}"

function on_error {
    local -i exit_code="${?}"
    local script_name
    script_name="${BASH_SOURCE[1]:-${0}}"
    script_name="${script_name##*/}"

    if [[ -n "${ORIGINAL_PWD:-}" && -d "${ORIGINAL_PWD}" ]]; then
        cd "${ORIGINAL_PWD}"
    fi

    case "${exit_code}" in
        "130")
            die "SIGINT received"
            ;;
        "143")
            die "SIGTERM received"
            ;;
        *)
            die "Script '${script_name}' failed (exit code ${exit_code})"
            ;;
    esac
}

function on_exit {
    if [[ -n "${ORIGINAL_PWD:-}" && -d "${ORIGINAL_PWD}" ]]; then
        cd "${ORIGINAL_PWD}"
    fi

    if declare -F cleanup >/dev/null; then
        cleanup
    fi
}

# Set by git_clone_pull_repo: "true" when the repo was cloned or received new commits
# shellcheck disable=SC2034  # consumed by sourcing installer scripts
declare GIT_REPO_CHANGED=true

function git_clone_pull_repo {
    local repo_url="$1"
    local repo_dir="$2"
    local force="${3:-false}"
    local repo_name="${4:-${repo_dir##*/}}"

    GIT_REPO_CHANGED=true

    if [[ ! -d "${repo_dir}" ]]; then
        log "Cloning ${repo_name}"
        if [[ "${force}" == "true" ]]; then
            git clone --depth 1 --quiet "${repo_url}" "${repo_dir}"
        else
            git clone --quiet "${repo_url}" "${repo_dir}"
        fi
    else
        log "Updating ${repo_name}"
        local old_head
        old_head="$(git -C "${repo_dir}" rev-parse HEAD)"
        if [[ "${force}" == "true" ]]; then
            git -C "${repo_dir}" fetch --depth 1 --quiet
            git -C "${repo_dir}" reset --hard --quiet origin/HEAD
        else
            git -C "${repo_dir}" pull --ff-only --quiet
        fi
        if [[ "$(git -C "${repo_dir}" rev-parse HEAD)" == "${old_head}" ]]; then
            # shellcheck disable=SC2034  # consumed by sourcing installer scripts
            GIT_REPO_CHANGED=false
        fi
    fi
}

# Usage: github_latest_release_tag "owner/repo" -> echoes tag (e.g. "v0.47.4"), empty on failure
function github_latest_release_tag {
    local repo="$1"
    local url
    if ! url="$(curl --fail --no-progress-meter --head --location \
        --output /dev/null --write-out '%{url_effective}' \
        "https://github.com/${repo}/releases/latest")"; then
        return 0
    fi
    echo "${url##*/}"
}

# Usage: parse_force_flag "${1:-}" -> echoes "true"/"false"
function parse_force_flag {
    if [[ "${1:-}" == "--force" ]]; then
        echo true
    else
        echo false
    fi
}

trap on_error ERR SIGINT SIGTERM
trap on_exit EXIT
