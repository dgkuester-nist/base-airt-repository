# Shared functions for setup.sh and uninstall.sh. This file is sourced, not run.
# shellcheck shell=bash

BLOCK_BEGIN='# >>> airt-base >>>'
BLOCK_END='# <<< airt-base <<<'
LAUNCHER_NAME='airt-spyder.desktop'

say() {
    printf '\n==> %s\n' "$*"
}

fail() {
    printf '\nERROR: %s\n' "$*" >&2
    exit 1
}

# The lines that activate the environment in a new terminal, given the
# repository folder and the environment name. A future pixi-pack deployment
# would substitute a line that sources the unpacked environment's activate.sh.
pixi_activation_lines() {
    local repo="$1" env="$2"
    cat <<EOF
export PATH="\$HOME/.pixi/bin:\$PATH"
# use the installed, locked package versions without contacting the network;
# to change packages, prefix the command: PIXI_FROZEN=false pixi add ...
export PIXI_FROZEN=true
if [ -d "$repo/.pixi/envs/$env" ] && [ "\$CONDA_PREFIX" != "$repo/.pixi/envs/$env" ]; then
    eval "\$(pixi shell-hook --as-is --manifest-path "$repo/pixi.toml" -e "$env" --change-ps1 true)"
    eval "\$(pixi completion --shell bash)"
fi
EOF
}

# Remove our block from ~/.bashrc, leaving everything else untouched.
remove_bashrc_block() {
    local bashrc="$HOME/.bashrc" tmp
    [ -f "$bashrc" ] || return 0
    grep -qF "$BLOCK_BEGIN" "$bashrc" || return 0

    tmp="$(mktemp)"
    awk -v begin="$BLOCK_BEGIN" -v end="$BLOCK_END" '
        $0 == begin { skipping = 1; next }
        $0 == end   { skipping = 0; next }
        !skipping   { print }
    ' "$bashrc" >"$tmp"
    # write through the existing file to keep its permissions (and any symlink)
    cat "$tmp" >"$bashrc"
    rm -f "$tmp"
}

# Put our block at the end of ~/.bashrc. The argument is the text to place
# between the markers. Safe to run repeatedly.
write_bashrc_block() {
    local lines="$1" bashrc="$HOME/.bashrc" backup="$HOME/.bashrc.airt-base.bak"

    touch "$bashrc"
    if [ ! -e "$backup" ]; then
        cp -p "$bashrc" "$backup"
    fi

    remove_bashrc_block
    {
        # make sure the block starts on its own line
        [ -s "$bashrc" ] && [ -n "$(tail -c 1 "$bashrc")" ] && echo
        echo "$BLOCK_BEGIN"
        echo "# Added by $(basename "$(dirname "$SCRIPT_DIR")")/scripts/setup.sh; remove with scripts/uninstall.sh"
        echo "$lines"
        echo "$BLOCK_END"
    } >>"$bashrc"
}

desktop_dir() {
    local dir=''
    if command -v xdg-user-dir >/dev/null 2>&1; then
        dir="$(xdg-user-dir DESKTOP 2>/dev/null || true)"
    fi
    # xdg-user-dir answers $HOME itself when no desktop folder is configured
    if [ -z "$dir" ] || [ "$dir" = "$HOME" ]; then
        dir="$HOME/Desktop"
    fi
    echo "$dir"
}

# Find Spyder's own icon inside the environment; fall back to a generic name.
spyder_icon() {
    local prefix="$1" candidate
    for candidate in \
        "$prefix/share/icons/spyder.png" \
        "$prefix"/lib/python3.*/site-packages/spyder/images/spyder.svg \
        "$prefix"/lib/python3.*/site-packages/spyder/images/spyder.png; do
        if [ -f "$candidate" ]; then
            echo "$candidate"
            return 0
        fi
    done
    echo 'spyder'
}

# Create the double-clickable Spyder icon on the desktop and in the
# applications menu.
install_launcher() {
    local repo="$1" env="$2" desktop apps target
    desktop="$(desktop_dir)"
    apps="$HOME/.local/share/applications"
    mkdir -p "$desktop" "$apps"

    for target in "$desktop/$LAUNCHER_NAME" "$apps/$LAUNCHER_NAME"; do
        cat >"$target" <<EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=Spyder (AirT)
Comment=Spyder with the AirT development environment
Exec="$repo/scripts/launch-spyder.sh"
Icon=$(spyder_icon "$repo/.pixi/envs/$env")
Path=$repo
Terminal=false
Categories=Development;IDE;
StartupWMClass=Spyder
EOF
        chmod +x "$target"
    done

    # GNOME only runs desktop icons that are marked as trusted
    if command -v gio >/dev/null 2>&1; then
        gio set "$desktop/$LAUNCHER_NAME" metadata::trusted true >/dev/null 2>&1 || true
    fi
}

remove_launcher() {
    rm -f "$(desktop_dir)/$LAUNCHER_NAME" "$HOME/.local/share/applications/$LAUNCHER_NAME"
}
