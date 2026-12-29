#!/usr/bin/env bash

set -Eeuo pipefail
shopt -s inherit_errexit

source "${HOME}/environment/lib/helpers.bash"

require_commands sudo apt

declare -ra APT_PACKAGES=(
    xorg
    build-essential
    pipewire-audio
    pulseaudio-utils
    pavucontrol
    network-manager
    network-manager-gnome
    dbus-x11
    bluetooth
    bluez
    bluez-firmware
    firmware-iwlwifi
    blueman
    x11-xserver-utils
    autorandr
    xdg-utils
    xdg-desktop-portal
    xdg-desktop-portal-gtk
    i3-wm
    i3lock
    rofi
    polybar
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
    nsxiv
    mpv
    imagemagick
    zip
    unzip
    unrar-free
    7zip
    tar
    img2pdf
    flameshot
    zbar-tools
    scrot
    hsetroot
    cowsay
    lolcat
    calendar
    fortune-mod
    espeak
    wmctrl
    xdotool
    xclip
    xsel
    xfe
    pkexec
    inotify-tools
    libnotify-bin
    luarocks
    yad
    keepassxc
    gnome-keyring
    libpam-gnome-keyring
    picom
    bash-completion
    curl
    zenity
    shellcheck
    entr
    libreoffice
    pandoc
    meld
    aria2
    redshift
    tmux
    brightnessctl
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

    # autorandr systemd drop-ins live in 2-system.bash with the rest of the
    # system-wide config.
}

main "$@"
