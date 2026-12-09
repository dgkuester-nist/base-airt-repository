#!/usr/bin/env bash
#
# One-time setup of the AirT development environment. Safe to run again.
#
#     scripts/setup.sh          full environment, including GPU packages
#     scripts/setup.sh nogpu    the same without the GPU packages
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"
# shellcheck source=scripts/lib.sh
source "$SCRIPT_DIR/lib.sh"

ENV_NAME="${1:-default}"
PIXI_VERSION='0.86.0'
PIXI="$HOME/.pixi/bin/pixi"
DEEPWAVE_CHANNEL='/opt/deepwave/conda-channels/airstack-conda'

case "$ENV_NAME" in
    default | nogpu) ;;
    *) fail "unknown environment '$ENV_NAME'. Use: scripts/setup.sh  or  scripts/setup.sh nogpu" ;;
esac

if [ "$(id -u)" -eq 0 ]; then
    fail "run this as your normal user, without sudo."
fi

if [ ! -d "$DEEPWAVE_CHANNEL" ]; then
    fail "$DEEPWAVE_CHANNEL was not found. This setup has to be run on an AirT."
fi

if [ ! -f "$REPO_DIR/.pixi/config.toml" ]; then
    fail ".pixi/config.toml is missing from this folder. It redirects downloads to a mirror the firewall allows; without it the install hangs. Run 'git pull' and try again."
fi

# 1. pixi, the tool that builds and manages the environment
if [ -x "$PIXI" ]; then
    say "pixi is already installed ($("$PIXI" --version))"
else
    say "Installing pixi $PIXI_VERSION into ~/.pixi"
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL https://pixi.sh/install.sh
    elif command -v wget >/dev/null 2>&1; then
        wget -qO- https://pixi.sh/install.sh
    else
        fail "neither curl nor wget is installed. Run: sudo apt install curl"
    fi | PIXI_VERSION="$PIXI_VERSION" PIXI_NO_PATH_UPDATE=1 sh
    [ -x "$PIXI" ] || fail "pixi did not install. Check the network connection and try again."
fi

# 2. the environment itself
cd "$REPO_DIR"
if [ -f pixi.lock ]; then
    say "Installing the '$ENV_NAME' environment (downloads several GB the first time; expect 10 minutes or more)"
    "$PIXI" install --frozen -e "$ENV_NAME"
else
    say "No pixi.lock yet: solving and installing the '$ENV_NAME' environment (this is slow)"
    PIXI_FROZEN=false "$PIXI" install -e "$ENV_NAME"
fi
# remembered for the desktop icon
echo "$ENV_NAME" >"$REPO_DIR/.pixi/airt-base-env"

# 3. activate the environment in every new terminal
say "Adding the environment to ~/.bashrc (backup of the original: ~/.bashrc.airt-base.bak)"
write_bashrc_block "$(pixi_activation_lines "$REPO_DIR" "$ENV_NAME")"

# 4. desktop icon
say "Creating the Spyder icon on the desktop"
install_launcher "$REPO_DIR" "$ENV_NAME"

# 5. check that it all works
say "Checking the environment"
if "$PIXI" run --as-is -e "$ENV_NAME" check; then
    say "Setup is complete."
else
    say "Setup finished, but some checks failed (see above)."
fi

cat <<EOF

Next steps:
  - Double-click "Spyder (AirT)" on the desktop. If asked, choose "Trust and Launch".
  - Or open a NEW terminal window and type:  spyder
EOF
