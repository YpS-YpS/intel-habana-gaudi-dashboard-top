#!/usr/bin/env bash
# uninstall.sh — remove gaudi-dash and hl-top.
set -eu

PREFIX="${HOME}/.local/bin"
SUDO=""
case "${1:-}" in
  --prefix) PREFIX="${2:?--prefix needs DIR}" ;;
  --system) PREFIX="/usr/local/bin"; SUDO="sudo" ;;
  -h|--help) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
esac

# Stop any running session first.
command -v tmux >/dev/null 2>&1 && tmux kill-session -t gaudi-dash 2>/dev/null || true

removed=0
for f in gaudi-dash hl-top; do
  if [[ -e "$PREFIX/$f" ]]; then
    $SUDO rm -f "$PREFIX/$f" && echo "removed $PREFIX/$f" && removed=1
  fi
done

if [[ $removed -eq 0 ]]; then
  echo "nothing to remove in $PREFIX"
fi

cat <<EOF

To remove the PATH entry from your shell rc, manually delete the lines:
  # intel-habana-gaudi-dashboard-top
  export PATH="$PREFIX:\$PATH"
from ~/.bashrc and/or ~/.zshrc.
EOF
