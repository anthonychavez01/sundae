#!/usr/bin/env bash
# kde-setup.sh -- the sundae desktop for KDE Plasma 6.
#
#   * tiling: windows arrange themselves (Krohnkite), one slim floating top bar
#   * Catppuccin Mocha (mauve) everywhere: colours, window borders, cursors,
#     icons, Konsole, login screen
#   * blur, wobbly windows, magic-lamp minimise, snappier animations
#   * keyboard-first shortcuts (printed at the end)
#
# Usage
#   kde-setup.sh                 inside KDE, as your normal user (asks for sudo once)
#   kde-setup.sh --system        root only: packages, cursors, login screen, tiling
#                                script. The sundae installer runs this in the new system.
#   kde-setup.sh --user          only the per-user desktop part (needs a running Plasma)
#   kde-setup.sh --user --once   same, then removes its first-login autostart entry
#
# Every run backs up your KDE settings to ~/.config/sundae-backup-<date>/ first.
set -uo pipefail

SELF="$(readlink -f "$0")"
FLAVOUR=mocha
ACCENT=mauve
THEME="catppuccin-$FLAVOUR-$ACCENT"          # SDDM theme name
CURSORS="$THEME-cursors"                     # cursor theme name
SHARE=/usr/share/sundae                      # system-wide files the user part reads
FONT="ComicShannsMono Nerd Font"
DESKTOPS=9
GAP=8                                        # pixels between tiled windows

pink=$'\e[38;2;243;139;168m'; off=$'\e[0m'
say()  { printf '%s==>%s %s\n' "$pink" "$off" "$*"; }
warn() { printf '%s  !%s %s\n' "$pink" "$off" "$*" >&2; }
fetch() { curl -fsSL --retry 3 -o "$2" "$1"; }   # fetch <url> <file>

# =============================================================================
# System part (root)
# =============================================================================
krohnkite_url() {
  # the release file name contains the version, so look it up
  local url
  url=$(curl -fsSL https://api.github.com/repos/anametologin/krohnkite/releases/latest 2>/dev/null |
        grep -oE '"browser_download_url": *"[^"]+\.kwinscript"' | grep -oE 'https://[^"]+' | head -1)
  if [ -z "$url" ]; then   # API rate-limited: read the release page instead
    local tag
    tag=$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/anametologin/krohnkite/releases/latest | sed 's|.*/tag/||')
    url=$(curl -fsSL "https://github.com/anametologin/krohnkite/releases/expanded_assets/$tag" 2>/dev/null |
          grep -oE 'href="[^"]+\.kwinscript"' | head -1 | sed -E 's|href="|https://github.com|; s|"$||')
  fi
  printf '%s' "$url"
}

system_part() {
  local tmp url
  tmp=$(mktemp -d)
  mkdir -p "$SHARE"

  say "Installing desktop packages (icons, fonts, login-screen libraries)"
  pacman -S --needed --noconfirm papirus-icon-theme otf-comicshanns-nerd ttf-nerd-fonts-symbols \
      qt6-svg qt6-declarative git curl unzip wget || warn "some packages failed to install"

  say "Catppuccin cursors"
  if fetch "https://github.com/catppuccin/cursors/releases/download/v2.0.0/$CURSORS.zip" "$tmp/cursors.zip"; then
    rm -rf "/usr/share/icons/$CURSORS"
    unzip -qo "$tmp/cursors.zip" -d /usr/share/icons/
  else warn "cursor download failed"; fi

  say "Catppuccin theme files for KDE and Konsole"
  rm -rf "$SHARE/catppuccin-kde"
  git clone -q --depth 1 https://github.com/catppuccin/kde.git "$SHARE/catppuccin-kde" ||
    warn "could not download the Catppuccin KDE theme"
  fetch "https://raw.githubusercontent.com/catppuccin/konsole/main/themes/catppuccin-$FLAVOUR.colorscheme" \
        "$SHARE/catppuccin-$FLAVOUR.colorscheme" || warn "could not download the Konsole colours"

  say "Catppuccin login screen"
  if fetch "https://github.com/catppuccin/sddm/releases/latest/download/$THEME-sddm.zip" "$tmp/sddm.zip"; then
    rm -rf "/usr/share/sddm/themes/$THEME"
    mkdir -p /usr/share/sddm/themes /etc/sddm.conf.d
    unzip -qo "$tmp/sddm.zip" -d /usr/share/sddm/themes/
    printf '[Theme]\nCurrent=%s\nCursorTheme=%s\n' "$THEME" "$CURSORS" > /etc/sddm.conf.d/sundae.conf
  else warn "login screen download failed"; fi

  say "Krohnkite tiling script"
  url=$(krohnkite_url)
  if [ -n "$url" ] && fetch "$url" "$tmp/krohnkite.kwinscript"; then
    kpackagetool6 -t KWin/Script -g -r krohnkite >/dev/null 2>&1 || true
    kpackagetool6 -t KWin/Script -g -i "$tmp/krohnkite.kwinscript" >/dev/null ||
      warn "Krohnkite did not install"
  else
    warn "Krohnkite download failed -- install it from System Settings > Window Management > KWin Scripts > Get New"
  fi

  rm -rf "$tmp"
}

# =============================================================================
# User part (your account, inside a running Plasma session)
# =============================================================================
kw() { kwriteconfig6 "$@"; }
# component shortcut:  sc <component> <action> <keys> <default keys> <description>
sc() { kw --file kglobalshortcutsrc --group "$1" --key "$2" "$3,$4,$5"; }
# app launch shortcut: app <desktop file> <keys>
app() { kw --file kglobalshortcutsrc --group services --group "$1" --key _launch "$2"; }

backup() {
  local b f
  b="$HOME/.config/sundae-backup-$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$b"
  for f in kwinrc kglobalshortcutsrc kdeglobals konsolerc kcminputrc plasmarc plasmashellrc \
           plasma-org.kde.plasma.desktop-appletsrc; do
    [ -f "$HOME/.config/$f" ] && cp "$HOME/.config/$f" "$b/"
  done
  say "Backed up your current KDE settings to ${b/#$HOME/\~}"
}

theme() {
  local src tmp
  say "Catppuccin colours and window borders"
  src="$SHARE/catppuccin-kde"
  tmp=$(mktemp -d)
  if [ -d "$src" ]; then cp -R "$src" "$tmp/kde"
  else git clone -q --depth 1 https://github.com/catppuccin/kde.git "$tmp/kde"; fi
  # 1 = Mocha, 4 = Mauve, 1 = Modern window buttons; cursors come from the system part
  (cd "$tmp/kde" && sh ./install.sh -q -n 1 4 1) || warn "Catppuccin KDE theme did not fully apply"
  rm -rf "$tmp"

  say "Cursors, icons and fonts"
  plasma-apply-cursortheme "$CURSORS" >/dev/null 2>&1 || kw --file kcminputrc --group Mouse --key cursorTheme "$CURSORS"
  kw --file kdeglobals --group Icons --key Theme Papirus-Dark
  [ -x /usr/lib/plasma-changeicons ] && /usr/lib/plasma-changeicons Papirus-Dark >/dev/null 2>&1
  kw --file kdeglobals --group General --key fixed "$FONT,11,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
}

konsole_profile() {
  local K="$HOME/.local/share/konsole" cs="$SHARE/catppuccin-$FLAVOUR.colorscheme"
  say "Konsole: Catppuccin, see-through with blur, your font, no clutter"
  mkdir -p "$K"
  if [ ! -f "$cs" ]; then
    cs="$K/catppuccin-$FLAVOUR.colorscheme"
    fetch "https://raw.githubusercontent.com/catppuccin/konsole/main/themes/catppuccin-$FLAVOUR.colorscheme" "$cs"
  fi
  sed -e 's/^Opacity=.*/Opacity=0.85/' -e 's/^Blur=.*/Blur=true/' \
      -e 's/^Description=.*/Description=sundae/' "$cs" > "$K/sundae.colorscheme"
  cat > "$K/sundae.profile" <<EOF
[Appearance]
ColorScheme=sundae
Font=$FONT,12,-1,5,400,0,0,0,0,0,0,0,0,0,0,1

[General]
Command=/usr/bin/zsh
Name=sundae
Parent=FALLBACK/
TerminalMargin=12

[Scrolling]
ScrollBarPosition=2
EOF
  kw --file konsolerc --group "Desktop Entry" --key DefaultProfile sundae.profile
  kw --file konsolerc --group KonsoleWindow --key ShowMenuBarByDefault false
}

effects() {
  say "Blur, wobbly windows, magic-lamp minimise, faster animations"
  kw --file kwinrc --group Plugins --key blurEnabled true
  kw --file kwinrc --group Plugins --key wobblywindowsEnabled true
  kw --file kwinrc --group Plugins --key magiclampEnabled true
  kw --file kwinrc --group Effect-blur --key BlurStrength 8
  kw --file kwinrc --group Effect-blur --key NoiseStrength 4
  kw --file kdeglobals --group KDE --key AnimationDurationFactor 0.7
}

tiling() {
  local k
  say "Tiling with gaps, $DESKTOPS workspaces"
  kw --file kwinrc --group Plugins --key krohnkiteEnabled true
  for k in screenGapLeft screenGapRight screenGapTop screenGapBottom screenGapBetween; do
    kw --file kwinrc --group Script-krohnkite --key "$k" "$GAP"
  done
  kw --file kwinrc --group Desktops --key Number "$DESKTOPS"
  kw --file kwinrc --group Desktops --key Rows 1
}

shortcuts() {
  local i shifted=('!' '@' '#' '$' '%' '^' '&' '*' '(')
  say "Keyboard shortcuts"
  # Super+1..9 = go to workspace, Super+Shift+1..9 = send window there
  for i in $(seq 1 9); do
    sc kwin "Switch to Desktop $i" "Meta+$i" "Meta+F$i"$'\t'"Ctrl+F$i" "Switch to Desktop $i"
    sc kwin "Window to Desktop $i" "Meta+${shifted[i-1]}"$'\t'"Meta+Shift+$i" "none" "Window to Desktop $i"
    sc plasmashell "activate task manager entry $i" "none" "Meta+$i" "Activate Task Manager Entry $i"
  done
  sc kwin "Window Close"       "Meta+Q"$'\t'"Alt+F4" "Alt+F4" "Close Window"
  sc kwin "Window Fullscreen"  "Meta+Shift+F" "none" "Make Window Fullscreen"
  # free keys the tiling script needs (Super+D, Super+T, Super+L, Super+Return)
  sc kwin "Show Desktop"       "none" "Meta+D" "Peek at Desktop"
  sc kwin "Edit Tiles"         "none" "Meta+T" "Toggle Tiles Editor"
  sc kwin "KrohnkiteSetMaster" "Meta+Shift+Return" "Meta+Return" "Krohnkite: Set master"
  sc ksmserver "Lock Session"  "Meta+Escape"$'\t'"Screensaver" "Meta+L"$'\t'"Screensaver" "Lock Session"
  sc plasmashell "manage activities" "none" "Meta+Q" "Show Activity Switcher"

  # apps
  app org.kde.konsole.desktop        "Meta+Return"$'\t'"Ctrl+Alt+T"
  app sundae-yazi.desktop            "Meta+E"
  app org.kde.dolphin.desktop        "Meta+Shift+E"
  app org.kde.krunner.desktop        "Meta+Space"$'\t'"Alt+Space"$'\t'"Alt+F2"$'\t'"Search"
  app org.kde.plasma.emojier.desktop "Meta+Ctrl+Alt+Shift+Space"

  mkdir -p "$HOME/.local/share/applications"
  cat > "$HOME/.local/share/applications/sundae-yazi.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=yazi
Comment=Terminal file manager
Icon=system-file-manager
Exec=konsole -e yazi
Terminal=false
Categories=System;FileManager;
EOF
}

top_bar() {
  say "One slim floating top bar: launcher | workspaces | clock | tray"
  local js='
var ps = panels();
for (var i = 0; i < ps.length; i++) { ps[i].remove(); }
var p = new Panel;
p.location = "top";
p.height = 34;
p.floating = true;
p.opacity = "translucent";
var k = p.addWidget("org.kde.plasma.kickoff");
k.currentConfigGroup = ["General"];
k.writeConfig("icon", "distributor-logo-archlinux");
var g = p.addWidget("org.kde.plasma.pager");
g.currentConfigGroup = ["General"];
g.writeConfig("displayedText", "Number");
p.addWidget("org.kde.plasma.panelspacer");
p.addWidget("org.kde.plasma.digitalclock");
p.addWidget("org.kde.plasma.panelspacer");
p.addWidget("org.kde.plasma.systemtray");
'
  gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell \
        --method org.kde.PlasmaShell.evaluateScript "$js" >/dev/null || warn "top bar not changed"
}

notify() {
  if command -v notify-send >/dev/null; then notify-send -a sundae "sundae" "$1"; fi
}

user_part() {
  if [ "$EUID" -eq 0 ]; then warn "run the desktop part as your normal user, not root"; return 1; fi
  if ! command -v kwriteconfig6 >/dev/null; then warn "KDE Plasma 6 is not installed"; return 1; fi
  # wait for Plasma (matters when this runs from autostart at first login)
  local n=0
  until gdbus introspect --session --dest org.kde.plasmashell --object-path /PlasmaShell >/dev/null 2>&1; do
    n=$((n + 1)); [ "$n" -gt 60 ] && { warn "start this from inside KDE (open Konsole)"; return 1; }
    sleep 1
  done
  sleep 2

  backup
  theme
  konsole_profile
  effects
  tiling
  shortcuts
  top_bar
  gdbus call --session --dest org.kde.KWin --object-path /KWin --method org.kde.KWin.reconfigure >/dev/null 2>&1 || true
}

summary() {
  cat <<EOF

${pink}sundae desktop is set up.${off}  Log out and back in once so every part loads.

  Super + Enter            terminal (Konsole)
  Super + E                yazi          Super + Shift + E   Dolphin
  Super + Space            search / run apps
  Super + Q                close window
  Super + H J K L          move focus left / down / up / right
  Super + Shift + H J K L  move the window
  Super + I / D            make the main area bigger / smaller
  Super + Shift + Enter    make this window the main one
  Super + \\                next layout   Super + T tile   Super + M one-at-a-time
  Super + F                float / unfloat this window
  Super + Shift + F        fullscreen
  Super + 1..9             go to workspace     Super + Shift + 1..9  send window there
  Super + W                overview of all windows
  Super + Esc              lock screen

  Undo: copy the files from the newest ~/.config/sundae-backup-* folder back
  into ~/.config and log out.
EOF
}

case "${1:-}" in
  --system)
    if [ "$EUID" -ne 0 ]; then exec sudo bash "$SELF" --system; fi
    system_part ;;
  --user)
    if [ "${2:-}" = --once ]; then
      mkdir -p "$HOME/.cache"
      exec >>"$HOME/.cache/sundae-desktop.log" 2>&1
      if user_part; then
        rm -f "$HOME/.config/autostart/sundae-desktop.desktop"
        notify "Your sundae desktop is ready. Log out and back in once to finish."
      fi
    else
      user_part && summary
    fi ;;
  "")
    sudo bash "$SELF" --system || warn "system part had problems -- continuing"
    user_part && summary ;;
  *)
    sed -n '2,20p' "$SELF"; exit 1 ;;
esac
