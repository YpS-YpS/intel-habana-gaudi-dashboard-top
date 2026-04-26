#!/usr/bin/env bash
# install.sh — one-shot installer for intel-habana-gaudi-dashboard-top.
#
# Local install (from a clone):
#   ./install.sh
#
# Remote install (no clone):
#   curl -fsSL https://raw.githubusercontent.com/YpS-YpS/intel-habana-gaudi-dashboard-top/main/install.sh | bash
#
# Flags:
#   --prefix DIR    install bin scripts to DIR     (default: $HOME/.local/bin)
#   --system        shorthand for --prefix /usr/local/bin (uses sudo)
#   --no-deps       don't try to install tmux/btop/htop
#   --no-path       don't touch shell rc files
#   -h, --help

set -euo pipefail

REPO_USER="YpS-YpS"
REPO_NAME="intel-habana-gaudi-dashboard-top"
RAW_BASE="https://raw.githubusercontent.com/${REPO_USER}/${REPO_NAME}/main"

PREFIX="${HOME}/.local/bin"
USE_SUDO=""
INSTALL_DEPS=1
TOUCH_PATH=1

bold()   { printf '\033[1m%s\033[0m\n' "$*"; }
info()   { printf '\033[36m• \033[0m%s\n' "$*"; }
ok()     { printf '\033[32m✓ \033[0m%s\n' "$*"; }
warn()   { printf '\033[33m! \033[0m%s\n' "$*" >&2; }
die()    { printf '\033[31m✗ \033[0m%s\n' "$*" >&2; exit 1; }

usage() {
  sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --prefix)    PREFIX="${2:?--prefix needs DIR}"; shift 2 ;;
    --system)    PREFIX="/usr/local/bin"; USE_SUDO="sudo"; shift ;;
    --no-deps)   INSTALL_DEPS=0; shift ;;
    --no-path)   TOUCH_PATH=0; shift ;;
    -h|--help)   usage; exit 0 ;;
    *)           die "unknown flag: $1" ;;
  esac
done

bold "intel-habana-gaudi-dashboard-top installer"

# ── 1. detect package manager ─────────────────────────────────────────────────
PM=""
PM_INSTALL=""
if command -v apt-get >/dev/null 2>&1; then
  PM="apt"; PM_INSTALL="apt-get install -y"
elif command -v dnf >/dev/null 2>&1; then
  PM="dnf"; PM_INSTALL="dnf install -y"
elif command -v yum >/dev/null 2>&1; then
  PM="yum"; PM_INSTALL="yum install -y"
elif command -v zypper >/dev/null 2>&1; then
  PM="zypper"; PM_INSTALL="zypper install -y"
elif command -v pacman >/dev/null 2>&1; then
  PM="pacman"; PM_INSTALL="pacman -S --noconfirm"
fi
if [[ -n "$PM" ]]; then
  ok "package manager: $PM"
else
  warn "no known package manager — will skip dep installation"
  INSTALL_DEPS=0
fi

# ── 2. core requirements ──────────────────────────────────────────────────────
if ! command -v hl-smi >/dev/null 2>&1; then
  warn "hl-smi not found in PATH — install the Habana / Intel Gaudi driver:"
  warn "  https://docs.habana.ai/en/latest/Installation_Guide/"
  warn "  hl-top will refuse to start until hl-smi is available."
fi

if ! command -v python3 >/dev/null 2>&1; then
  die "python3 is required (for hl-top). Install python3 and re-run."
fi

# ── 3. optional deps (tmux, btop, htop) ───────────────────────────────────────
maybe_sudo() {
  if [[ -n "$USE_SUDO" ]]; then
    "$USE_SUDO" "$@"
  elif [[ "$EUID" -eq 0 ]]; then
    "$@"
  elif command -v sudo >/dev/null 2>&1; then
    sudo "$@"
  else
    "$@"
  fi
}

needed=()
for dep in tmux btop htop; do
  command -v "$dep" >/dev/null 2>&1 || needed+=("$dep")
done

if [[ ${#needed[@]} -gt 0 && $INSTALL_DEPS -eq 1 ]]; then
  info "installing missing deps: ${needed[*]}"
  if ! maybe_sudo $PM_INSTALL "${needed[@]}"; then
    warn "package install failed — install ${needed[*]} manually and re-run"
  else
    ok "installed ${needed[*]}"
  fi
elif [[ ${#needed[@]} -gt 0 ]]; then
  warn "missing (skipped): ${needed[*]} — install them manually for full dashboard"
else
  ok "tmux, btop, htop already present"
fi

# ── 4. install scripts ────────────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$0" 2>/dev/null || echo "$0")")" && pwd)"

write_bin() {
  local name="$1" dest="$PREFIX/$1"
  if [[ -f "$SCRIPT_DIR/bin/$name" ]]; then
    info "copying $name from $SCRIPT_DIR/bin/"
    if [[ -n "$USE_SUDO" ]]; then
      sudo install -m 0755 "$SCRIPT_DIR/bin/$name" "$dest"
    else
      install -m 0755 "$SCRIPT_DIR/bin/$name" "$dest"
    fi
  else
    info "downloading $name from $RAW_BASE/bin/"
    local tmp; tmp="$(mktemp)"
    if command -v curl >/dev/null 2>&1; then
      curl -fsSL "$RAW_BASE/bin/$name" -o "$tmp" || die "download failed: $name"
    elif command -v wget >/dev/null 2>&1; then
      wget -qO "$tmp" "$RAW_BASE/bin/$name" || die "download failed: $name"
    else
      die "need curl or wget to fetch $name"
    fi
    if [[ -n "$USE_SUDO" ]]; then
      sudo install -m 0755 "$tmp" "$dest"
    else
      install -m 0755 "$tmp" "$dest"
    fi
    rm -f "$tmp"
  fi
  ok "installed $dest"
}

if [[ -n "$USE_SUDO" ]]; then
  sudo mkdir -p "$PREFIX"
else
  mkdir -p "$PREFIX"
fi

write_bin hl-top
write_bin gaudi-dash

# ── 5. PATH setup ─────────────────────────────────────────────────────────────
if [[ $TOUCH_PATH -eq 1 ]]; then
  case ":$PATH:" in
    *":$PREFIX:"*) ok "$PREFIX already on PATH" ;;
    *)
      added=0
      for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
        [[ -f "$rc" ]] || continue
        if ! grep -Fq "$PREFIX" "$rc" 2>/dev/null; then
          {
            printf '\n# intel-habana-gaudi-dashboard-top\n'
            printf 'export PATH="%s:$PATH"\n' "$PREFIX"
          } >> "$rc"
          ok "added $PREFIX to PATH in $rc"
          added=1
        fi
      done
      if [[ $added -eq 1 ]]; then
        info "open a new shell, or:  source ~/.bashrc"
      fi
      ;;
  esac
fi

bold "done."
echo
echo "  Run:  gaudi-dash         # full multi-pane dashboard"
echo "  Or:   hl-top             # standalone Gaudi monitor"
echo "  Stop: gaudi-dash kill"
echo
