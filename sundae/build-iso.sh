#!/usr/bin/env bash
# build-iso.sh -- build the sundae ISO from your dotfiles.
#
# Lives in ~/dotfiles/sundae/. Every run starts from a fresh copy of Arch's
# official "releng" profile, adds sundae on top, and builds. Run it again
# after any change to your dotfiles to get an up-to-date ISO.
set -euo pipefail

DOT="$(cd "$(dirname "$0")/.." && pwd)"     # ~/dotfiles
HERE="$DOT/sundae"
PROFILE="$HOME/sundae-iso"                  # the generated archiso profile
WORK="$HOME/sundae-work"                    # scratch space (several GB, removed after)
OUT="$HOME/sundae-out"                      # the finished ISO
WIN="/mnt/c/Users/ithelpdesk1"              # copy the ISO here for Windows, if it exists
CONFIGS=(zsh starship tmux nvim bat fastfetch)

say() { printf '\e[38;2;243;139;168m==>\e[0m %s\n' "$*"; }
sudo -v   # ask for the password once, then keep it fresh for the whole build
( while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done ) &

say "Checking archiso is installed"
sudo pacman -S --needed --noconfirm archiso

say "Starting from a fresh copy of Arch's releng profile"
sudo rm -rf "$PROFILE" "$WORK"
cp -r /usr/share/archiso/configs/releng "$PROFILE"
R="$PROFILE/airootfs"

say "Adding the sundae payload"
mkdir -p "$R/root/sundae" "$R/usr/local/bin"
for pkg in "${CONFIGS[@]}"; do
  cp -r "$DOT/$pkg" "$R/root/sundae/"
done
cp "$DOT/packages.txt"       "$R/root/sundae/"
cp "$HERE/sundae-post.sh"    "$R/root/sundae/"
cp "$HERE/kde-setup.sh"      "$R/root/sundae/"
cp "$HERE/sundae-install"    "$R/usr/local/bin/"

say "Branding"
printf '\n  Welcome to sundae.\n  Type  sundae-install  to install it.\n\n' > "$R/etc/motd"
sed -i -e 's/^iso_name=.*/iso_name="sundae"/' \
       -e 's/^iso_application=.*/iso_application="sundae Live"/' \
       -e 's/^iso_publisher=.*/iso_publisher="chavez"/' "$PROFILE/profiledef.sh"
# boot-menu titles: "Arch Linux install medium" -> "sundae installer"
grep -rl "Arch Linux install medium" "$PROFILE" 2>/dev/null \
  | xargs -r sed -i 's/Arch Linux install medium/sundae installer/g'

# archiso resets file modes, so scripts must be listed to stay executable
sed -i 's|^file_permissions=(|file_permissions=(\n  ["/usr/local/bin/sundae-install"]="0:0:755"\n  ["/root/sundae/sundae-post.sh"]="0:0:755"|' \
  "$PROFILE/profiledef.sh"

say "Building (15-30 minutes, needs internet and ~10 GB free)"
sudo rm -rf "$OUT"
sudo mkarchiso -v -w "$WORK" -o "$OUT" "$PROFILE"
sudo rm -rf "$WORK"

ISO="$(ls "$OUT"/sundae-*.iso)"
say "Built: $ISO"
if [ -d "$WIN" ]; then
  cp "$ISO" "$WIN/"
  say "Copied to $WIN (your Windows user folder)"
fi
