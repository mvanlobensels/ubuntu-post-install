#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

#-----------------------------------------
# UI helpers
#-----------------------------------------
if [ -t 1 ]; then
  BOLD=$'\033[1m'; DIM=$'\033[2m'
  RED=$'\033[31m'; GREEN=$'\033[32m'; YELLOW=$'\033[33m'; CYAN=$'\033[36m'; RESET=$'\033[0m'
else
  BOLD=""; DIM=""; RED=""; GREEN=""; YELLOW=""; CYAN=""; RESET=""
fi

LOG_FILE="$(mktemp -t ubuntu-setup.XXXXXX.log)"
SUDO_KEEPALIVE_PID=""

cleanup() {
  [ -n "$SUDO_KEEPALIVE_PID" ] && kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
  rm -f "$LOG_FILE"
  tput cnorm 2>/dev/null || true
}
trap cleanup EXIT

header() {
  printf "\n${BOLD}${CYAN}━━━ %s ━━━${RESET}\n" "$1"
}

skip() {
  printf "  ${DIM}○ %s${RESET}\n" "$1"
}

note() {
  printf "  ${DIM}%s${RESET}\n" "$1"
}

run() {
  local label="$1"; shift
  local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
  local n=${#frames[@]}
  local start=$SECONDS

  : > "$LOG_FILE"
  ("$@") >>"$LOG_FILE" 2>&1 &
  local pid=$!
  local i=0
  tput civis 2>/dev/null || true
  while kill -0 "$pid" 2>/dev/null; do
    printf "\r  ${CYAN}%s${RESET} %s" "${frames[i]}" "$label"
    i=$(( (i+1) % n ))
    sleep 0.1
  done
  local status=0
  wait "$pid" || status=$?
  tput cnorm 2>/dev/null || true
  local elapsed=$(( SECONDS - start ))
  if [ "$status" -eq 0 ]; then
    printf "\r\033[K  ${GREEN}✓${RESET} %s ${DIM}(%ds)${RESET}\n" "$label" "$elapsed"
  else
    printf "\r\033[K  ${RED}✗${RESET} %s ${DIM}(%ds)${RESET}\n" "$label" "$elapsed"
    printf "${DIM}── command output ──${RESET}\n"
    cat "$LOG_FILE"
    printf "${DIM}─────────────────────${RESET}\n"
    return "$status"
  fi
}

#-----------------------------------------
# Start
#-----------------------------------------
printf "\n${BOLD}${CYAN}Ubuntu post-install setup${RESET}\n"
note "Requesting sudo up-front so the rest runs without prompts."
sudo -v
( while true; do sudo -n true; sleep 60; kill -0 $$ 2>/dev/null || exit; done ) &
SUDO_KEEPALIVE_PID=$!

#-----------------------------------------
# Update & upgrade
#-----------------------------------------
header "System update"
run "Updating package lists"    sudo apt-get update -qq
run "Upgrading packages"        sudo apt-get upgrade -y -qq

#-----------------------------------------
# Basic tools
#-----------------------------------------
header "Basic tools"
run "Installing basic tools" sudo apt-get install -y -qq \
  curl wget git unzip ca-certificates gnupg lsb-release \
  software-properties-common apt-transport-https

#-----------------------------------------
# Google Chrome
#-----------------------------------------
header "Google Chrome"
if ! command -v google-chrome &> /dev/null; then
  run "Downloading Chrome" wget -q -O /tmp/google-chrome.deb \
    https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
  run "Installing Chrome"  sudo apt-get install -y -qq /tmp/google-chrome.deb
  rm -f /tmp/google-chrome.deb
else
  skip "Chrome already installed"
fi

#-----------------------------------------
# Visual Studio Code
#-----------------------------------------
header "Visual Studio Code"
if ! command -v code &> /dev/null; then
  run "Adding Microsoft APT repo" bash -euo pipefail -c '
    wget -qO- https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor > /tmp/ms.gpg
    sudo install -o root -g root -m 644 /tmp/ms.gpg /etc/apt/keyrings/packages.microsoft.gpg
    sudo sh -c "echo \"deb [arch=amd64 signed-by=/etc/apt/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/code stable main\" > /etc/apt/sources.list.d/vscode.list"
    rm -f /tmp/ms.gpg
    sudo apt-get update -qq
  '
  run "Installing VS Code" sudo apt-get install -y -qq code
else
  skip "VS Code already installed"
fi

#-----------------------------------------
# Docker
#-----------------------------------------
header "Docker"
if ! command -v docker &> /dev/null; then
  run "Adding Docker APT repo" bash -euo pipefail -c '
    sudo install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    sudo apt-get update -qq
  '
  run "Installing Docker" sudo apt-get install -y -qq \
    docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  run "Adding $USER to docker group" sudo usermod -aG docker "$USER"
else
  skip "Docker already installed"
fi

#-----------------------------------------
# nvm + Node.js
#-----------------------------------------
header "Node.js (via nvm)"
if [ ! -d "$HOME/.nvm" ]; then
  run "Installing nvm" bash -euo pipefail -c '
    curl -s -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
  '
else
  skip "nvm already installed"
fi
. "$HOME/.nvm/nvm.sh"
run "Installing Node.js 22" nvm install 22

#-----------------------------------------
# Claude Code
#-----------------------------------------
header "Claude Code"
if ! command -v claude &> /dev/null; then
  run "Installing Claude Code" npm install -g --silent @anthropic-ai/claude-code
else
  skip "Claude Code already installed"
fi

#-----------------------------------------
# uv
#-----------------------------------------
header "uv (Python)"
if ! command -v uv &> /dev/null; then
  run "Installing uv" bash -euo pipefail -c '
    curl -LsSf https://astral.sh/uv/install.sh | sh
  '
else
  skip "uv already installed"
fi

#-----------------------------------------
# Rust + ohcrab
#-----------------------------------------
header "Rust + ohcrab"
if ! command -v rustc &> /dev/null; then
  run "Installing rustup" bash -euo pipefail -c '
    curl --proto "=https" --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --quiet
  '
else
  skip "Rust already installed"
fi
. "$HOME/.cargo/env"
if ! command -v ohcrab &> /dev/null; then
  run "Installing ohcrab (this takes a while)" cargo install --quiet ohcrab
else
  skip "ohcrab already installed"
fi

#-----------------------------------------
# Terminator
#-----------------------------------------
header "Terminator"
run "Installing Terminator"  sudo apt-get install -y -qq terminator
run "Applying Terminator config" bash -euo pipefail -c "
  mkdir -p '$HOME/.config/terminator'
  cp '$SCRIPT_DIR/terminator/config' '$HOME/.config/terminator/config'
"

#-----------------------------------------
# Zsh + Oh My Zsh
#-----------------------------------------
header "Zsh + Oh My Zsh"
run "Installing Zsh" sudo apt-get install -y -qq zsh
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  run "Installing Oh My Zsh" bash -euo pipefail -c '
    RUNZSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
  '
else
  skip "Oh My Zsh already installed"
fi

if [ "$SHELL" != "$(which zsh)" ]; then
  note "Setting Zsh as default shell (will prompt for your password)..."
  chsh -s "$(which zsh)"
fi

#-----------------------------------------
# Powerlevel10k
#-----------------------------------------
header "Powerlevel10k"
P10K_DIR="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k"
if [ ! -d "$P10K_DIR" ]; then
  run "Cloning Powerlevel10k" git clone --quiet --depth=1 \
    https://github.com/romkatv/powerlevel10k.git "$P10K_DIR"
else
  skip "Powerlevel10k already installed"
fi

#-----------------------------------------
# Configure .zshrc and .p10k.zsh
#-----------------------------------------
header "Shell config"
run "Copying .zshrc"    cp "$SCRIPT_DIR/.zshrc"    "$HOME/.zshrc"
run "Copying .p10k.zsh" cp "$SCRIPT_DIR/.p10k.zsh" "$HOME/.p10k.zsh"

#-----------------------------------------
# Meslo Nerd Font
#-----------------------------------------
header "Meslo Nerd Font"
FONT_DIR="$HOME/.local/share/fonts"
if ! ls "$FONT_DIR"/MesloLG*NerdFont* &> /dev/null; then
  run "Installing Meslo Nerd Font" bash -euo pipefail -c "
    mkdir -p '$FONT_DIR'
    tmp=\$(mktemp --suffix=.zip)
    wget -q -O \"\$tmp\" https://github.com/ryanoasis/nerd-fonts/releases/latest/download/Meslo.zip
    unzip -o -q \"\$tmp\" -d '$FONT_DIR'
    rm -f \"\$tmp\"
    fc-cache -f '$FONT_DIR' > /dev/null
  "
else
  skip "Meslo Nerd Font already installed"
fi

#-----------------------------------------
# Finish
#-----------------------------------------
printf "\n${BOLD}${GREEN}✓ Setup complete.${RESET}\n"
printf "${DIM}Log out and back in for Docker group and font changes to apply.${RESET}\n\n"
