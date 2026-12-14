#!/usr/bin/env bash
# install.sh: turn a fresh Arch (WSL) into my setup
set -euo pipefail
DOTFILES="$(cd "$(dirname "$0")" && pwd)"

echo "==> Installing packages"
sudo pacman -Syu --needed --noconfirm - < "$DOTFILES/packages.txt"

echo "==> Setting locale"
sudo sed -i 's/^#en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
sudo locale-gen
echo 'LANG=en_US.UTF-8' | sudo tee /etc/locale.conf >/dev/null

echo "==> Setting zsh as the shell"
[ "$SHELL" = /usr/bin/zsh ] || chsh -s /usr/bin/zsh

echo "==> Linking configs"
[ -f ~/.zshrc ] && [ ! -L ~/.zshrc ] && mv ~/.zshrc ~/.zshrc.bak
cd "$DOTFILES"
for pkg in zsh starship tmux nvim bat fastfetch git; do
  stow --restow "$pkg"
done
bat cache --build >/dev/null

echo "==> Done. Open a new terminal."
