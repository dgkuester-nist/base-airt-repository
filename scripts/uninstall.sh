#!/usr/bin/env bash
#
# Undo what setup.sh changed outside this folder: the block in ~/.bashrc and
# the desktop icon. The repository, the installed environment and pixi itself
# are left in place.
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "$SCRIPT_DIR/lib.sh"

say "Removing the environment from ~/.bashrc"
remove_bashrc_block

say "Removing the Spyder desktop icon"
remove_launcher

cat <<EOF

Done. New terminal windows will no longer activate the environment.

To also free the disk space used by the environment, delete this folder:
    $(dirname "$SCRIPT_DIR")/.pixi/envs
EOF
