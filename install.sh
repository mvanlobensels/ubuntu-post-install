#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Starting Ubuntu setup..."

#-----------------------------------------
# Update & upgrade
#-----------------------------------------
echo "Updating system..."
sudo apt update && sudo apt upgrade -y

#-----------------------------------------
# Basic tools
#-----------------------------------------
echo "Installing basic tools..."
sudo apt install -y curl wget git unzip ca-certificates gnupg lsb-release software-properties-common apt-transport-https

#-----------------------------------------
# Google Chrome
#-----------------------------------------
echo "Installing Google Chrome..."
if ! command -v google-chrome &> /dev/null; then
  wget -q -O /tmp/google-chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
  sudo apt install -y /tmp/google-chrome.deb
  rm /tmp/google-chrome.deb
else
  echo "Chrome already installed."
fi

#-----------------------------------------
# Visual Studio Code
#-----------------------------------------
echo "Installing Visual Studio Code..."
if ! command -v code &> /dev/null; then
  wget -qO- https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor > packages.microsoft.gpg
  sudo install -o root -g root -m 644 packages.microsoft.gpg /etc/apt/keyrings/packages.microsoft.gpg
  sudo sh -c 'echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/code stable main" > /etc/apt/sources.list.d/vscode.list'
  sudo apt update
  sudo apt install -y code
  rm -f packages.microsoft.gpg
else
  echo "VS Code already installed."
fi

#-----------------------------------------
# Docker
#-----------------------------------------
echo "Installing Docker..."
if ! command -v docker &> /dev/null; then
  sudo install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
    https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
    | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
  sudo apt update
  sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  sudo usermod -aG docker $USER
else
  echo "Docker already installed."
fi

#-----------------------------------------
# nvm + Node.js
#-----------------------------------------
echo "Installing nvm and Node.js..."
if [ ! -d "$HOME/.nvm" ]; then
  curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
fi

. "$HOME/.nvm/nvm.sh"
nvm install 22

echo "Verifying Node.js installation..."
node -v || echo "Node.js not found in current shell. Restart terminal to verify."
npm -v || echo "npm not found in current shell. Restart terminal to verify."

#-----------------------------------------
# Claude Code via npm
#-----------------------------------------
echo "Installing Claude Code..."
if ! command -v claude &> /dev/null; then
  npm install -g @anthropic-ai/claude-code
else
  echo "Claude Code already installed."
fi

#-----------------------------------------
# uv (Python tool manager)
#-----------------------------------------
echo "Installing uv..."
if ! command -v uv &> /dev/null; then
  curl -LsSf https://astral.sh/uv/install.sh | sh
else
  echo "uv already installed."
fi

#-----------------------------------------
# Rust + ohcrab
#-----------------------------------------
echo "Installing Rust..."
if ! command -v rustc &> /dev/null; then
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
fi
. "$HOME/.cargo/env"

echo "Installing ohcrab..."
if ! command -v ohcrab &> /dev/null; then
  cargo install ohcrab
else
  echo "ohcrab already installed."
fi

#-----------------------------------------
# Terminator
#-----------------------------------------
echo "Installing Terminator..."
sudo apt install -y terminator

echo "Applying Terminator config..."
mkdir -p "$HOME/.config/terminator"
cp "$SCRIPT_DIR/terminator/config" "$HOME/.config/terminator/config"

#-----------------------------------------
# Zsh + Oh My Zsh
#-----------------------------------------
echo "Installing Zsh + Oh My Zsh..."
sudo apt install -y zsh

if [ ! -d "$HOME/.oh-my-zsh" ]; then
  RUNZSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
else
  echo "Oh My Zsh already installed."
fi

if [ "$SHELL" != "$(which zsh)" ]; then
  echo "Setting Zsh as default shell..."
  chsh -s $(which zsh)
fi

#-----------------------------------------
# Powerlevel10k
#-----------------------------------------
echo "Installing Powerlevel10k..."
P10K_DIR="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k"
if [ ! -d "$P10K_DIR" ]; then
  git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$P10K_DIR"
else
  echo "Powerlevel10k already installed."
fi

#-----------------------------------------
# Configure .zshrc and .p10k.zsh
#-----------------------------------------
echo "Configuring .zshrc and .p10k.zsh..."
cp "$SCRIPT_DIR/.zshrc" "$HOME/.zshrc"
cp "$SCRIPT_DIR/.p10k.zsh" "$HOME/.p10k.zsh"

#-----------------------------------------
# Meslo Nerd Font
#-----------------------------------------
echo "Installing Meslo Nerd Font..."
FONT_DIR="$HOME/.local/share/fonts"
mkdir -p "$FONT_DIR"
if ! ls "$FONT_DIR"/MesloLG*NerdFont* &> /dev/null; then
  TMP_ZIP="$(mktemp --suffix=.zip)"
  wget -q -O "$TMP_ZIP" https://github.com/ryanoasis/nerd-fonts/releases/latest/download/Meslo.zip
  unzip -o -q "$TMP_ZIP" -d "$FONT_DIR"
  rm -f "$TMP_ZIP"
  fc-cache -f "$FONT_DIR"
else
  echo "Meslo Nerd Font already installed."
fi

#-----------------------------------------
# Finish
#-----------------------------------------
echo "Setup complete. Please log out and log back in for Docker group and font changes to apply."