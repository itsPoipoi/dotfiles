# Dotfiles for Omarchy

🖥️ Designed for Omarchy, featuring Hyprland WM, Kitty terminal, Neovim editor, and Zsh shell with an interactive installer.

<br>

# 🚀 Quick Start

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/itsPoipoi/dotfiles/refs/heads/omarchy/remote.sh)"
```

<br>

# ✨ Features

- **🎯 Interactive Installer**: Menu-driven setup with full / selective install options
- **🔄 Backup & Restore**: Automatic config backups with easy restoration
- **🏠 Hyprland WM**: Tiling window manager with custom keybindings and animations
- **🐱 Kitty Terminal**: GPU-accelerated terminal with themes and plugins
- **📝 [Neovim Editor](https://github.com/itsPoipoi/neovim)**: Full IDE setup with LSP, treesitter, and custom plugins
- **🐚 Zsh Shell**: Powerline prompt with zinit plugin manager
- **🛠️ Developer Tools**: fastfetch, yazi, lazygit, and more productivity tools
- **💻 Kanata**: Advanced modular keyboard remapping with custom mods: angle mod, modtaps, extra layer, homerow mods

<details><summary> Kanata Preview: </summary>
<br>
<p align="center"><img src="https://raw.githubusercontent.com/itsPoipoi/dotfiles/refs/heads/omarchy/kanata/preview-ergo-l-mods.png"></p>
</details>

## 🎛️ Interactive Installer

The installer provides three main options:

### 1. Full Automated Install

Runs all components with intelligent skip logic for already-configured items.

### 2. Selective Install

Choose specific components to install using number/letter keys:

- `1-0`: Select modules 1-10
- `a-z`: Select modules 11+
- `q`: Return to main menu

### 3. Backup & Restore

- Create backups of current configurations
- Restore from previous backups
- Backups stored in `~/.dots-backup/`

### Backup Coverage

Automatically backs up:

- Neovim config (`~/.config/nvim/`)
- SSH keys
- Git configuration
- Hyprland, Kitty, and other symlinked configs

## 📦 Components

### Window Manager

- **Hyprland**: Tiling WM with custom keybindings, workspaces, and effects

### Terminal & Shell

- **Kitty**: Fast, GPU-accelerated terminal
- **Zsh**: Shell with zinit plugin manager

### Editor & Tools

- **[Neovim](https://github.com/itsPoipoi/neovim)**: Full IDE with LSP, debugging, and git integration
- **fastfetch**: System information display
- **yazi**: Terminal file manager
- **lazygit**: Terminal Git UI
- **Various CLI tools**: fzf, ripgrep, etc.

### Utilities

- **Folio**: Omarchy's file manager (`SUPER + SHIFT + E`)

## ⚙️ Configuration

### File Structure

```
~/dotfiles/
├── fastfetch/     # System info tool
├── hypr/          # Hyprland window manager
├── kanata/        # Keyboard remapper
├── kitty/         # Terminal emulator
├── lazygit/       # Git TUI
├── yazi/          # File manager
├── zshrc/         # Zsh configuration
└── setup.sh       # Interactive installer
... and more ...
```
