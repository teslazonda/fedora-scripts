
#!/usr/bin/env bash

set -Eeuo pipefail

echo "==> Checking DNF5..."
if ! command -v dnf5 >/dev/null 2>&1; then
    echo "ERROR: DNF5 is not installed."
    exit 1
fi

echo "==> Updating system packages..."
sudo dnf5 upgrade --refresh -y

echo "==> Installing development tools..."
sudo dnf5 group install -y development-tools

echo "==> Installing development dependencies..."
sudo dnf5 install -y \
    curl \
    git \
    wget \
    zsh \
    vim-enhanced \
    openssl-devel \
    pkgconf-pkg-config \
    rust \
    cargo \
    rustfmt

echo "==> Setting Zsh as default shell..."
ZSH_PATH="$(command -v zsh)"

if ! grep -Fxq "$ZSH_PATH" /etc/shells; then
    echo "Adding Zsh to /etc/shells..."
    echo "$ZSH_PATH" | sudo tee -a /etc/shells >/dev/null
fi

CURRENT_SHELL="$(getent passwd "$USER" | cut -d: -f7)"

if [ "$CURRENT_SHELL" != "$ZSH_PATH" ]; then
    chsh -s "$ZSH_PATH"
fi

echo "==> Setting Vim as default Git editor..."
git config --global core.editor "vim"

echo "==> Installing Oh My Zsh..."
if [ ! -d "$HOME/.oh-my-zsh" ]; then
    RUNZSH=no CHSH=no sh -c \
        "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi

echo "==> Installing zsh-syntax-highlighting..."
ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
PLUGIN_DIR="$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"

mkdir -p "$ZSH_CUSTOM/plugins"

if [ ! -d "$PLUGIN_DIR" ]; then
    git clone https://github.com/zsh-users/zsh-syntax-highlighting.git \
        "$PLUGIN_DIR"
fi

echo "==> Configuring Oh My Zsh plugins..."
ZSHRC="$HOME/.zshrc"
touch "$ZSHRC"

if grep -q '^plugins=' "$ZSHRC"; then
    if ! grep '^plugins=' "$ZSHRC" | grep -q 'zsh-syntax-highlighting'; then
        sed -i '/^plugins=/ s/)/ zsh-syntax-highlighting)/' "$ZSHRC"
    fi
else
    echo 'plugins=(zsh-syntax-highlighting)' >> "$ZSHRC"
fi

echo "==> Installing Visual Studio Code repository..."
if [ ! -f /etc/yum.repos.d/vscode.repo ]; then
    sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc

    sudo tee /etc/yum.repos.d/vscode.repo >/dev/null <<'EOF'
[code]
name=Visual Studio Code
baseurl=https://packages.microsoft.com/yumrepos/vscode
enabled=1
gpgcheck=1
gpgkey=https://packages.microsoft.com/keys/microsoft.asc
EOF
fi

echo "==> Installing Visual Studio Code..."
sudo dnf5 install -y code

echo "==> Configuring Vim..."
VIMRC="$HOME/.vimrc"
touch "$VIMRC"

if ! grep -Fq 'inoremap jk <Esc>' "$VIMRC"; then
    cat >> "$VIMRC" <<'EOF'

" Use 'jk' to exit insert mode
inoremap jk <Esc>
EOF
fi

echo "==> Verifying Git editor..."
git config --global --get core.editor

echo
echo "========================================"
echo " Installation completed successfully!"
echo "========================================"
echo
echo "Installed:"
echo "  - Development Tools"
echo "  - Git, Curl, Wget"
echo "  - Zsh + Oh My Zsh"
echo "  - zsh-syntax-highlighting"
echo "  - Rust + Cargo + Rustfmt"
echo "  - Vim configuration"
echo "  - Git default editor: Vim"
echo "  - Visual Studio Code"
echo
echo "NOTE: Restart your terminal or run:"
echo "  exec zsh"
echo
echo "If Zsh is not your login shell, log out and back in."
