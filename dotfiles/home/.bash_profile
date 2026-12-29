#!/usr/bin/env bash

if [[ -d "${HOME}/bin" ]]; then
    PATH="${HOME}/bin:${PATH}"
fi

if [[ -d "${HOME}/.local/bin" ]]; then
    PATH="${HOME}/.local/bin:${PATH}"
fi

if [[ -d "${HOME}/.opencode/bin" ]]; then
    PATH="${HOME}/.opencode/bin:${PATH}"
fi

if [[ -d "${HOME}/.cargo/bin" ]]; then
    PATH="${HOME}/.cargo/bin:${PATH}"
fi

if [[ -d "${HOME}/go/bin" ]]; then
    PATH="${HOME}/go/bin:${PATH}"
fi

if [[ -d "${HOME}/environment/bin" ]]; then
    PATH="${HOME}/environment/bin:${PATH}"
fi

export PATH

if [[ "$(tty)" == "/dev/tty1" && -z "${DISPLAY}${WAYLAND_DISPLAY}" ]] && command -v start-sway >/dev/null; then
    start-sway 2>"${HOME}/.cache/sway.log"
fi
