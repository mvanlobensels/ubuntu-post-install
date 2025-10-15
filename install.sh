#!/usr/bin/env bash
set -e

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
sudo apt install -y curl wget git ca-certificates gnupg lsb-release software-properties-common apt-transport-https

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
# Terminator
#-----------------------------------------
echo "Installing Terminator..."
sudo apt install -y terminator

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
# Configure .zshrc
#-----------------------------------------
echo "Configuring .zshrc..."
ZSHRC="$HOME/.zshrc"
if ! grep -q 'ZSH_THEME="agnoster"' "$ZSHRC"; then
  sed -i 's/^ZSH_THEME=.*/ZSH_THEME="agnoster"/' "$ZSHRC" || echo 'ZSH_THEME="agnoster"' >> "$ZSHRC"
fi

if ! grep -q 'export DEFAULT_USER=' "$ZSHRC"; then
  echo "export DEFAULT_USER=$USER" >> "$ZSHRC"
fi

#-----------------------------------------
# Powerline fonts
#-----------------------------------------
echo "Installing Powerline fonts..."
sudo apt-get install -y fonts-powerline

#-----------------------------------------
# Set terminal font (Monospace, size 11)
#-----------------------------------------
# echo "Setting Terminator font to Monospace 11..."
# TERMINATOR_CONFIG="$HOME/.config/terminator/config"
# mkdir -p "$(dirname "$TERMINATOR_CONFIG")"
# if [ ! -f "$TERMINATOR_CONFIG" ]; then
#   cat <<EOF > "$TERMINATOR_CONFIG"
# [global_config]
#   title_font = Monospace 11
# [profiles]
#   [[default]]
#     font = Monospace 11
# EOF
# else
#   sed -i '/font =/d' "$TERMINATOR_CONFIG"
#   echo "    font = Monospace 11" >> "$TERMINATOR_CONFIG"
# fi

#-----------------------------------------
# Finish
#-----------------------------------------
echo "Setup complete. Please log out and log back in for Docker group and font changes to apply."