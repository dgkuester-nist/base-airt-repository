#!/usr/bin/env bash
#
# Start Spyder inside the AirT environment. This is what the desktop icon runs.
# A desktop icon does not read ~/.bashrc, so the environment is selected here.
#
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"
PIXI="$HOME/.pixi/bin/pixi"

ENV_NAME='default'
if [ -f "$REPO_DIR/.pixi/airt-base-env" ]; then
    ENV_NAME="$(cat "$REPO_DIR/.pixi/airt-base-env")"
fi

LOG_DIR="$HOME/.cache/airt-base"
LOG="$LOG_DIR/spyder.log"
mkdir -p "$LOG_DIR"

cd "$REPO_DIR" || exit 1
if ! "$PIXI" run --as-is --manifest-path "$REPO_DIR/pixi.toml" -e "$ENV_NAME" spyder "$@" >"$LOG" 2>&1; then
    message="Spyder did not start. Details are in $LOG"
    echo "$message" >&2
    if command -v zenity >/dev/null 2>&1; then
        zenity --error --title='Spyder (AirT)' --text="$message" 2>/dev/null
    fi
    exit 1
fi
