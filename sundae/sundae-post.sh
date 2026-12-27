#!/usr/bin/env bash
# sundae-post.sh -- runs INSIDE the newly installed system (through arch-chroot).
# Installs the sundae packages, applies the configs to every user, adds VM
# helpers when installed in a VM, and names the boot menu "sundae".
#
# No `set -e` on purpose: one package that fails to install should not stop
# the configs from being applied.
set -uo pipefail

S=/opt/sundae
VIRT="${1:-none}"
CONFIGS=(zsh starship tmux nvim bat fastfetch)
pink=$'\e[38;2;243;139;168m'; off=$'\e[0m'
say() { printf '%s==>%s %s\n' "$pink" "$off" "$*"; }

# --- packages ----------------------------------------------------------------
say "Updating and installing the sundae packages"
pacman -Syu --noconfirm
mapfile -t PKGS < <(grep -Ev '^[[:space:]]*(#|$)' "$S/packages.txt")
if ! pacman -S --needed --noconfirm "${PKGS[@]}"; then
  say "Some packages failed as a group -- installing them one by one"
  for p in "${PKGS[@]}"; do
    pacman -S --needed --noconfirm "$p" >/dev/null 2>&1 || echo "    skipped: $p"
  done
fi

# --- VM helpers: screen resizing, shared clipboard ---------------------------
case "$VIRT" in
  oracle)
    say "VirtualBox detected -- adding guest additions"
    pacman -S --needed --noconfirm virtualbox-guest-utils && systemctl enable vboxservice ;;
  kvm|qemu)
    say "QEMU/KVM detected -- adding the guest agent"
    pacman -S --needed --noconfirm qemu-guest-agent spice-vdagent && systemctl enable qemu-guest-agent ;;
  microsoft)
    say "Hyper-V detected -- adding the Hyper-V tools"
    pacman -S --needed --noconfirm hyperv && systemctl enable hv_kvp_daemon hv_vss_daemon ;;
esac

# --- configs -----------------------------------------------------------------
say "Applying the sundae configs"
# /etc/skel is copied into the home of every user created from now on
for pkg in "${CONFIGS[@]}"; do
  [ -d "$S/$pkg" ] && cp -r "$S/$pkg/." /etc/skel/
done
useradd -D -s /usr/bin/zsh

# ...and the users archinstall already created
while IFS=: read -r name _ uid _ _ home _; do
  { [ "$uid" -ge 1000 ] && [ "$uid" -lt 60000 ] && [ -d "$home" ]; } || continue
  for pkg in "${CONFIGS[@]}"; do
    [ -d "$S/$pkg" ] && cp -r "$S/$pkg/." "$home/"
  done
  chown -R "$name:" "$home"
  chsh -s /usr/bin/zsh "$name" >/dev/null
  su - "$name" -c 'bat cache --build' >/dev/null 2>&1 || true
  echo "    set up user: $name"
done < /etc/passwd

# --- desktop: tiling, Catppuccin everywhere, blur, shortcuts ------------------
# The system part runs now; the per-user part runs once at each user's first
# KDE login (it needs a running desktop), then removes its autostart entry.
if [ -f "$S/kde-setup.sh" ] && command -v kpackagetool6 >/dev/null; then
  say "Preparing the sundae desktop"
  bash "$S/kde-setup.sh" --system
  mkdir -p /etc/skel/.config/autostart
  printf '%s\n' '[Desktop Entry]' 'Type=Application' 'Name=sundae desktop setup' \
    "Exec=bash $S/kde-setup.sh --user --once" 'NoDisplay=true' 'X-KDE-autostart-phase=2' \
    > /etc/skel/.config/autostart/sundae-desktop.desktop
  while IFS=: read -r name _ uid _ _ home _; do
    { [ "$uid" -ge 1000 ] && [ "$uid" -lt 60000 ] && [ -d "$home" ]; } || continue
    install -d -o "$name" -g "$(id -gn "$name")" "$home/.config" "$home/.config/autostart"
    install -m644 -o "$name" -g "$(id -gn "$name")" \
      /etc/skel/.config/autostart/sundae-desktop.desktop "$home/.config/autostart/"
  done < /etc/passwd
fi

# --- boot menu: call it sundae, and find Windows for dual boot -----------------
if [ -f /etc/default/grub ]; then
  say "Boot menu: naming it sundae and looking for Windows"
  pacman -S --needed --noconfirm os-prober ntfs-3g
  sed -i 's/^GRUB_DISTRIBUTOR=.*/GRUB_DISTRIBUTOR="sundae"/' /etc/default/grub
  if grep -qE '^#?GRUB_DISABLE_OS_PROBER=' /etc/default/grub; then
    sed -i -E 's/^#?GRUB_DISABLE_OS_PROBER=.*/GRUB_DISABLE_OS_PROBER=false/' /etc/default/grub
  else
    echo 'GRUB_DISABLE_OS_PROBER=false' >> /etc/default/grub
  fi
  grub-mkconfig -o /boot/grub/grub.cfg
fi

say "sundae setup finished"
