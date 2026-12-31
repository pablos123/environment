#!/usr/bin/env bash

set -Eeuo pipefail
shopt -s inherit_errexit

source "${HOME}/environment/lib/helpers.bash"

require_commands chmod

declare -rA WEB_APPS=(
    ["whatsapp"]="https://web.whatsapp.com/"
    ["instagram"]="https://instagram.com/"
    ["discord"]="https://discord.com/channels/@me"
    ["telegram"]="https://web.telegram.org/a/"
    ["spotify"]="https://open.spotify.com/"
    ["music"]="https://music.youtube.com/"
    ["skype"]="https://web.skype.com/"
    ["excalidraw"]="https://excalidraw.com/"
    ["chatgpt"]="https://chatgpt.com/"
    ["teams"]="https://teams.live.com/v2"
    ["tidal"]="https://tidal.com/"
    ["gmail"]="https://mail.google.com/mail/u/0/"
    ["desmos"]="https://www.desmos.com/calculator"
)

function main {
    log "Creating web app launchers"

    local app_name
    for app_name in "${!WEB_APPS[@]}"; do
        local app_url="${WEB_APPS[${app_name}]}"

        local app_instance="${app_url#https://}"
        app_instance="${app_instance%%/*}"

        local app_exec="${HOME}/bin/${app_name}"
        cat >"${app_exec}" <<EOF
#!/usr/bin/env bash

set -Eeuo pipefail
shopt -s inherit_errexit

function main {
    if swaymsg '[app_id="^chrome-${app_instance}__"] focus' &>/dev/null; then
        return 0
    fi

    chrome --app="${app_url}"
}

main "\$@"
EOF

        chmod +x "${app_exec}"
    done
}

main "$@"
