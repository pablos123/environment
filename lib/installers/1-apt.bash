#!/usr/bin/env bash

set -Eeuo pipefail
shopt -s inherit_errexit

source "${HOME}/environment/lib/helpers.bash"

require_commands sudo apt

declare -ra APT_PACKAGES=(
    build-essential
    pipewire-audio
    pulseaudio-utils
    pavucontrol
    network-manager
    bluetooth
    bluez
    bluez-firmware
    firmware-iwlwifi
    xdg-utils
    xdg-desktop-portal
    xdg-desktop-portal-gtk
    sway
    xwayland
    xdg-desktop-portal-wlr
    wl-clipboard
    grim
    slurp
    vim
    duf
    jq
    git
    bat
    tree
    stow
    at
    fd-find
    gpg
    direnv
    ripgrep
    hyperfine
    progress
    htop
    btop
    nvtop
    wavemon
    lsb-release
    upower
    solaar
    ncal
    valgrind
    zathura
    zathura-djvu
    zathura-ps
    zathura-cb
    ffmpeg
    imv
    mpv
    imagemagick
    zip
    unzip
    unrar-free
    7zip
    tar
    img2pdf
    zbar-tools
    cowsay
    lolcat
    calendar
    fortune-mod
    espeak
    thunar
    pkexec
    inotify-tools
    libnotify-bin
    luarocks
    keepassxc
    gnome-keyring
    libpam-gnome-keyring
    bash-completion
    curl
    zenity
    shellcheck
    entr
    libreoffice
    pandoc
    meld
    aria2
    tmux
    inxi
    eza
    thunderbird
    gnome-themes-extra
    papirus-icon-theme
    fonts-noto-color-emoji
    fwupd
    sshfs
    keyd
    shfmt
)

declare -ra IMAGE_TYPES=(
    image/avif
    image/gif
    image/jpeg
    image/png
    image/svg+xml
    image/tiff
    image/webp
)

function main {
    log "Updating system packages"
    sudo apt update >/dev/null
    sudo apt full-upgrade --yes >/dev/null

    log "Installing APT packages"
    sudo apt install --yes "${APT_PACKAGES[@]}" >/dev/null

    if command -v fdfind >/dev/null; then
        log "Creating fd compatibility symlink"
        mkdir --parents "${HOME}/.local/bin"
        local fdfind_path
        fdfind_path="$(command -v fdfind)"
        ln --symbolic --force "${fdfind_path}" "${HOME}/.local/bin/fd"
    fi

    log "Setting default applications"
    xdg-mime default thunar.desktop inode/directory
    xdg-mime default imv-dir.desktop "${IMAGE_TYPES[@]}"
}

main "$@"
