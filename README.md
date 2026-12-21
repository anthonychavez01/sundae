# sundae

```
███████╗██╗   ██╗███╗   ██╗██████╗  █████╗ ███████╗
██╔════╝██║   ██║████╗  ██║██╔══██╗██╔══██╗██╔════╝
███████╗██║   ██║██╔██╗ ██║██║  ██║███████║█████╗
╚════██║██║   ██║██║╚██╗██║██║  ██║██╔══██║██╔══╝
███████║╚██████╔╝██║ ╚████║██████╔╝██║  ██║███████╗
╚══════╝ ╚═════╝ ╚═╝  ╚═══╝╚═════╝ ╚═╝  ╚═╝╚══════╝
```

**sundae** is my personal Arch-Linux-based distribution: Arch Linux plus my own shell, editor, tools and theme, packaged so it can be rebuilt anywhere with a single command.

It runs in three places:

- **WSL**, on Windows: the terminal setup, installed with `install.sh`
- **a virtual machine**, from the sundae ISO
- **a real PC**, dual-booted next to Windows, from the same ISO

Everything is themed in **[Catppuccin Mocha](https://catppuccin.com)**.

> sundae is a work in progress. I'm learning Linux by building it, and this repo grows as I do. See the [Roadmap](#roadmap).

---

## What's inside

| Area | Tools |
|---|---|
| Shell | **zsh** with autosuggestions, syntax highlighting and an arrow-key completion menu; **starship** prompt (Catppuccin Powerline); **fastfetch** with the SUNDAE logo |
| Editor | **Neovim** with [LazyVim](https://www.lazyvim.org): Python, JSON, TOML, Markdown and Docker support, transparent Catppuccin theme |
| Terminal workflow | **tmux** (sessions, splits, sundae status bar), **yazi** (terminal file manager) |
| Modern CLI | `eza`, `bat`, `fd`, `ripgrep`, `fzf`, `zoxide`, `btop`, `tealdeer` |
| Git | `lazygit`, `git-delta` for readable diffs, GitHub CLI |
| Font | ComicShannsMono Nerd Font |
| Desktop (ISO install) | KDE Plasma |

---

## Repository layout

The folders are managed with **[GNU stow](https://www.gnu.org/software/stow/)**. Each folder mirrors the home directory, and `stow <folder>` links its files into place.

```
.
├── zsh/            .zshrc
├── starship/       .config/starship.toml
├── tmux/           .config/tmux/tmux.conf
├── nvim/           .config/nvim/        (LazyVim config)
├── bat/            .config/bat/
├── fastfetch/      .config/fastfetch/   (SUNDAE logo + layout)
├── git/            .gitconfig
├── sundae/         build-iso.sh, sundae-install, sundae-post.sh
├── install.sh      sets up an existing Arch system
└── packages.txt    every package sundae installs
```

---

## Install

### On an existing Arch system (including Arch on WSL)

```bash
sudo pacman -S --needed git
git clone https://github.com/anthonychavez01/sundae ~/dotfiles
~/dotfiles/install.sh
```

`install.sh` does four things:

- installs everything in `packages.txt`
- sets the locale to `en_US.UTF-8`
- makes zsh the default shell
- links all the configs with stow

Open a new terminal when it finishes. For the icons to show, your terminal needs a **Nerd Font**; sundae uses *ComicShannsMono Nerd Font*.

### From the ISO (VM or dual boot)

1. **Build the ISO** on any Arch system:
   ```bash
   ~/dotfiles/sundae/build-iso.sh
   ```
   It starts from Arch's official `releng` profile, adds sundae, and runs `mkarchiso`.
2. **Boot it** in VirtualBox (enable EFI), or from a USB stick written with Rufus in DD mode.
3. **Install it** by running `sundae-install` in the live system. It runs Arch's guided installer (`archinstall`) with an on-screen checklist for VM or dual-boot setups, then applies the sundae setup to the new system:
   - installs the packages
   - copies the configs to every user and sets zsh as the shell
   - adds guest tools when it's running in a VM
   - names the boot menu **sundae** and adds Windows to it when dual booting

> ⚠️ For dual boot: back up first, save your BitLocker recovery key, turn off Fast Startup and Secure Boot, and only install into free space you've made by shrinking Windows.

---

## Shortcuts

| Command | Does |
|---|---|
| `update` | update the whole system |
| `dots` | go to the repo |
| `reload` | reload the shell config |
| `mkcd <dir>` | make a folder and enter it |
| `y` | open yazi; your shell stays in the folder you browsed to |
| `ll` / `la` / `tree` | detailed list / include hidden files / tree view |
| `gs`, `ga`, `gc "msg"`, `gp` | git status, add, commit, push |
| `lg` | lazygit |
| `c drive` / `c yazi` | *(WSL only)* go to, or browse, your Windows user folder |
| `wtconf` | *(WSL only)* edit Windows Terminal settings in Neovim and back them up |

**tmux:** the prefix is `Ctrl+b`. `prefix |` splits side by side, `prefix -` splits top and bottom, `prefix r` reloads the config, and `prefix d` detaches.

**Neovim:** `Space` opens the LazyVim command menu, and `jk` leaves insert mode.

---

## Roadmap

- [x] Arch on WSL as the build machine
- [x] zsh, starship, fastfetch logo, tmux, Neovim, yazi, modern CLI tools
- [x] Catppuccin Mocha across the terminal, prompt, editor, tmux and git diffs
- [x] One-command setup (`install.sh`) and package list
- [x] ISO builder and installer scripts
- [ ] First ISO build
- [ ] Install and test in VirtualBox
- [ ] KDE Plasma layout: a Windows-plus-macOS hybrid with a dock, top bar, global menu and KRunner
- [ ] Save the KDE settings into this repo
- [ ] Dual boot on real hardware
- [ ] My own package repository (PKGBUILDs) and a graphical installer (Calamares)

---

## Credits

Built on the work of [Arch Linux](https://archlinux.org) and [archiso](https://wiki.archlinux.org/title/Archiso), [LazyVim](https://www.lazyvim.org), [Catppuccin](https://catppuccin.com), [Starship](https://starship.rs), [fastfetch](https://github.com/fastfetch-cli/fastfetch), [yazi](https://yazi-rs.github.io) and [Nerd Fonts](https://www.nerdfonts.com).
