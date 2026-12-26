#!/usr/bin/env bash

# Modern Interactive Installer for Dotfiles
# Color constants
GREEN=$'\e[0;32m'
RED=$'\e[0;31m'
YELLOW=$'\e[0;33m'
BLUE=$'\e[0;34m'
NC=$'\e[0m' # No Color

# Global variables
MODULES=("system_deps" "shell_setup" "sddm_setup" "layout_setup" "remote_luks" "neovim_config" "boot_menu_timeout" "ssh_service" "ssh_keys" "git_config" "kanata_setup" "vesktop_setup" "spicetify_setup" "webapps_cleanup" "themes_setup" "plugins_setup" "stow_config" "voxtype_setup" "extras_setup")
MODULE_NAMES=("System Dependencies" "Shell Setup (zsh)" "SDDM Setup" "Layout Setup" "Remote LUKS" "Neovim Config" "Boot Menu Timeout" "SSH Service" "SSH Keys" "Git Config" "Kanata Setup" "Vesktop Setup" "Spicetify Setup" "WebApps Cleanup" "Themes Setup" "Plugins Setup" "Stow Config" "Voxtype Setup" "Extras Setup")

# Utility functions
print_header() {
  echo -e "${BLUE}================================${NC}"
  echo -e "${BLUE}  Dotfiles Installer${NC}"
  echo -e "${BLUE}================================${NC}"
  echo
}

print_error() {
  echo -e "${RED}Error: $1${NC}" >&2
}

print_success() {
  echo -e "${GREEN}$1${NC}"
}

confirm_action() {
  local prompt="$1"
  local default="${2:-n}"
  local response

  echo -e "${YELLOW}$prompt${NC}"
  echo -e "${RED}Press ${GREEN}Y ${RED}to accept / ${GREEN}N ${RED}to decline [Y/n]:${NC}"
  read -n 1 -r response
  echo

  case "$response" in
  [yY]) return 0 ;;
  [nN]) return 1 ;;
  "") [[ "$default" == "y" ]] && return 0 || return 1 ;;
  *) return 1 ;;
  esac
}

# Module functions
install_system_deps() {
  echo -e "${YELLOW}Installing system dependencies...${NC}"

  if ! yay -S --noconfirm --needed base-devel gcc make yazi ffmpeg perl-image-exiftool mediainfo rich-cli dua-cli 7zip rar ouch nushell jq socat sshfs rsync poppler lsof fzf zoxide glow grc eza tree-sitter-cli npm pandoc-cli nwg-displays libcanberra sound-theme-freedesktop resvg imagemagick ueberzugpp git ripgrep fd unzip neovim trash-cli bat fastfetch stow man-db less zsh; then
    print_error "Failed to install base packages"
    return 1
  fi

  if ! omarchy-install-terminal kitty; then
    print_error "Failed to install kitty terminal"
    return 1
  fi

  if ! yay -S --noconfirm --needed ntfs-3g dosfstools xfsprogs f2fs-tools udftools; then
    print_error "Failed to install filesystem tools"
    return 1
  fi

  # All at once: they depend on each other, and naming a missing one fails the lot
  local fcitx_pkgs=()
  mapfile -t fcitx_pkgs < <(pacman -Qq | grep '^fcitx5')
  if ((${#fcitx_pkgs[@]})); then
    yay -Rs --noconfirm "${fcitx_pkgs[@]}" || print_error "Failed to remove fcitx5"
  fi
  mkdir -p "$HOME/.local/bin"
  ln -s "$(command -v 7z)" "$HOME/.local/bin/7zz"

  print_success "System dependencies installed."
}

install_shell_setup() {
  local skip_confirm="$1"
  if [[ "$SHELL" != "/usr/bin/zsh" ]]; then
    if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Change default shell to zsh?"; then
      shell_setup_exists="1"
      echo -e "${GREEN}Making zsh the default shell.${NC}"
      if ! chsh -s "$(which zsh)"; then
        print_error "Failed to change default shell. You may need to run this manually."
        return 1
      fi
    else
      echo -e "${GREEN}Keeping current shell: $SHELL${NC}"
    fi
  else
    echo -e "${GREEN}Zsh is already the default shell.${NC}"
  fi
}

install_sddm_setup() {
  local skip_confirm="$1"
  if [[ -f /etc/sddm.conf.d/autologin.conf ]]; then
    if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Setup SDDM?"; then
      yay -S --noconfirm --needed sddm
      sudo systemctl enable sddm
      sudo rm -f /etc/sddm.conf.d/autologin.conf
      bash -c "$(curl -fsSL https://raw.githubusercontent.com/keyitdev/sddm-astronaut-theme/master/setup.sh)"
      rm -rf "$HOME/sddm-astronaut-theme/"
    else
      echo -e "${GREEN}Skipping SDDM setup.${NC}"
    fi
  else
    echo -e "${GREEN}SDDM already configured.${NC}"
  fi
}

install_layout_setup() {
  local skip_confirm="$1"
  if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Setup Ergo-L keyboard layout for LUKS/SDDM?"; then
    boot_rebuild_needed="1"
    sudo cp ~/dotfiles/extras/ergol-boot.map /usr/share/kbd/keymaps/i386/qwerty/
    sudo cp ~/dotfiles/extras/vconsole.conf /etc/vconsole.conf
    # After the copy, so the XKB lines the unlock screen reads are not overwritten
    sudo localectl --no-convert set-x11-keymap fr pc105 ergol_iso
  else
    echo -e "${GREEN}Skipping keyboard layout setup.${NC}"
  fi
}

install_remote_luks() {
  local skip_confirm="$1"
  if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Setup remote SSH unlock for LUKS encryption?"; then
    if ! yay -S --noconfirm --needed busybox tinyssh mkinitcpio-netconf mkinitcpio-tinyssh mkinitcpio-utils; then
      print_error "Failed to install remote unlock packages"
      return 1
    fi
    boot_rebuild_needed="1"
    sudo cp ~/dotfiles/extras/root_key /etc/tinyssh/root_key
    sudo chmod 600 /etc/tinyssh/root_key
    if ! sudo test -d /etc/tinyssh/sshkeydir; then
      sudo sh -c 'tinyssh-convert /etc/tinyssh/sshkeydir < /etc/ssh/ssh_host_ed25519_key'
    fi
    sudo chmod 700 /etc/tinyssh/sshkeydir
    sudo chmod 600 /etc/tinyssh/sshkeydir/ed25519.pk
    sudo omarchy-boot-cmdline set remote-luks "ip=:::::eth0:dhcp"
    sudo cp ~/dotfiles/extras/zz-remote-luks.conf /etc/mkinitcpio.conf.d/zz-remote-luks.conf
  else
    echo -e "${GREEN}Skipping remote SSH unlock setup.${NC}"
  fi
}

# luautf8 makes nvim-spider and the custom mini.ai textobjects Unicode-aware
# (accented French letters, ’ as punctuation). Loaded from ~/.luarocks by the
# nvim config (lua/plugins/spider.lua and mini-ai.lua).
install_luautf8_rock() {
  if [[ -f "$HOME/.luarocks/lib/lua/5.1/lua-utf8.so" ]]; then
    echo -e "${GREEN}luautf8 rock already installed.${NC}"
    return 0
  fi
  echo -e "${YELLOW}Installing luautf8 rock for Neovim (LuaJIT / Lua 5.1)...${NC}"
  if ! yay -S --noconfirm --needed luarocks lua51; then
    print_error "Failed to install luarocks and lua51"
    return 1
  fi
  if ! luarocks --lua-version 5.1 --local install luautf8; then
    print_error "Failed to install the luautf8 rock"
    return 1
  fi
}

install_neovim_config() {
  local skip_confirm="$1"
  if [[ ! -f ~/.config/nvim/lua/plugins/yazi.lua ]]; then
    if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Import Neovim config?"; then
      echo -e "${YELLOW}Installing Neovim config...${NC}"
      mv ~/.config/nvim{,.bak} 2>/dev/null || true
      \rm -rf ~/.local/share/nvim 2>/dev/null || true
      \rm -rf ~/.local/state/nvim 2>/dev/null || true
      \rm -rf ~/.cache/nvim 2>/dev/null || true
      if ! git clone https://github.com/itsPoipoi/neovim.git "${XDG_CONFIG_HOME:-$HOME/.config}"/nvim; then
        print_error "Failed to clone Neovim config repository"
        return 1
      fi
      install_luautf8_rock
    else
      echo -e "${GREEN}Skipping Neovim config import.${NC}"
    fi
  else
    echo -e "${GREEN}Neovim config already imported.${NC}"
    install_luautf8_rock
  fi
}

# Uses menu-hidden, not 0: with Windows on the same ESP, omarchy-boot-sync raises
# "timeout 0" to 5. Hold Space at startup to see the menu, or boot Windows with:
#   systemctl reboot --boot-loader-entry=auto-windows
install_boot_menu_timeout() {
  local skip_confirm="$1"
  local loader_conf="/boot/loader/loader.conf"
  if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Hide the boot menu?"; then
    if [[ ! -f "$loader_conf" ]]; then
      print_error "$loader_conf not found (is systemd-boot installed?)"
      return 1
    fi
    if grep -q '^timeout ' "$loader_conf"; then
      sudo sed -i 's/^timeout .*/timeout menu-hidden/' "$loader_conf"
    else
      echo "timeout menu-hidden" | sudo tee -a "$loader_conf" >/dev/null
    fi
  else
    echo -e "${GREEN}Skipping boot menu timeout.${NC}"
  fi
}

install_ssh_service() {
  local skip_confirm="$1"
  if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Enable SSH service and firewall rules?"; then
    sudo ufw enable
    sudo ufw default deny incoming
    sudo ufw default allow outgoing
    sudo ufw allow from 192.168.1.0/24 to any port 22
    sudo ufw allow from 100.64.0.0/10 to any port 22
    sudo ufw deny 22
    sudo ufw reload
    sudo sed -i 's/^#\(Pubkey.*ion\).*$/\1 yes/g' "/etc/ssh/sshd_config"
    sudo sed -i 's/^#\(Password.*ion\).*$/\1 no/g' "/etc/ssh/sshd_config"
    sudo systemctl enable --now sshd.service
  else
    echo -e "${GREEN}Skipping SSH setup.${NC}"
  fi
}

install_ssh_keys() {
  local skip_confirm="$1"
  if [[ ! -f ~/.ssh/id_rsa.pub ]]; then
    if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Generate SSH key?"; then
      if ! ssh-keygen -t rsa -b 4096 -C 'poipoigit@gmail.com'; then
        print_error "Failed to generate SSH key"
        return 1
      fi
    else
      echo -e "${GREEN}Skipping SSH key generation.${NC}"
    fi
  else
    echo -e "${GREEN}SSH key already exists.${NC}"
  fi
}

install_git_config() {
  local skip_confirm="$1"
  if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Set Git global config?"; then
    echo -e "${YELLOW}Default config:${NC}"
    echo "  Name: itsPoipoi"
    echo "  Email: poipoigit@gmail.com"
    echo "  Pull rebase: false"

    if confirm_action "Use default Git config?" "y"; then
      git config --global pull.rebase false || print_error "Failed to set git pull.rebase"
      git config --global user.name 'itsPoipoi' || print_error "Failed to set git user.name"
      git config --global user.email 'poipoigit@gmail.com' || print_error "Failed to set git user.email"
    else
      read -rp "Enter Git name: " git_name
      read -rp "Enter Git email: " git_email
      if confirm_action "Enable pull rebase?"; then
        git config --global pull.rebase true || print_error "Failed to set git pull.rebase"
      else
        git config --global pull.rebase false || print_error "Failed to set git pull.rebase"
      fi
      if [[ -n "$git_name" ]]; then git config --global user.name "$git_name" || print_error "Failed to set git user.name"; fi
      if [[ -n "$git_email" ]]; then git config --global user.email "$git_email" || print_error "Failed to set git user.email"; fi
    fi
  else
    echo -e "${GREEN}Skipping Git config.${NC}"
  fi
}

install_kanata_setup() {
  local skip_confirm="$1"
  if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Run Kanata install script?"; then
    /bin/bash ~/dotfiles/kanata/kanata-setup.sh
  else
    echo -e "${GREEN}Skipping Kanata setup.${NC}"
  fi
}

install_vesktop_setup() {
  local skip_confirm="$1"
  if [[ ! -f /usr/bin/vesktop ]]; then
    if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Setup Discord (Vesktop)?"; then
      yay -S --needed --noconfirm vesktop-bin
      omarchy-webapp-remove Discord
    else
      echo -e "${GREEN}Skipping Vesktop setup.${NC}"
    fi
  else
    echo -e "${GREEN}Vesktop already installed.${NC}"
  fi
}

install_spicetify_setup() {
  if [[ ! -f "$HOME/.spicetify/spicetify" ]]; then
    if confirm_action "Setup Spicetify? (Spotify needs to be logged in first!)"; then
      sudo chmod a+wr /opt/spotify
      sudo chmod a+wr /opt/spotify/Apps -R
      curl -fsSL https://raw.githubusercontent.com/spicetify/cli/main/install.sh | sh
      ~/.spicetify/spicetify config spotify_path "/opt/spotify"
      \cp -r "$HOME/dotfiles/extras/better-local-files/" "$HOME/.config/spicetify/CustomApps"
      ~/.spicetify/spicetify config custom_apps lyrics-plus
      ~/.spicetify/spicetify config custom_apps better-local-files
      \cp -f "$HOME/dotfiles/extras/keyboardShortcut.js" "$HOME/.spicetify/Extensions/"
      \cp -f "$HOME/dotfiles/extras/immersiveView.js" "$HOME/.spicetify/Extensions/"
      \cp -f "$HOME/dotfiles/extras/youtubekeybinds.js" "$HOME/.spicetify/Extensions/"
      \cp -f "$HOME/dotfiles/extras/spotifyBackup.js" "$HOME/.spicetify/Extensions/"
      ~/.spicetify/spicetify config extensions keyboardShortcut.js
      ~/.spicetify/spicetify config extensions immersiveView.js
      ~/.spicetify/spicetify config extensions youtubekeybinds.js
      ~/.spicetify/spicetify config extensions spotifyBackup.js
      ~/.spicetify/spicetify backup apply
      rm -f "$HOME/dotfiles/install.log"
    else
      echo -e "${GREEN}Skipping Spicetify setup.${NC}"
    fi
  else
    echo -e "${GREEN}Spicetify already set up.${NC}"
  fi
}

install_webapps_cleanup() {
  local skip_confirm="$1"
  if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Remove undesirable Omarchy WebApps?"; then
    echo -e "${GREEN}Removing undesirable WebApps...${NC}"
    omarchy-webapp-remove Basecamp
    omarchy-webapp-remove Figma
    omarchy-webapp-remove Fizzy
    omarchy-webapp-remove GitHub
    omarchy-webapp-remove Discord
    omarchy-webapp-remove "Google Photos"
    omarchy-webapp-remove HEY
    omarchy-webapp-remove X
    omarchy-webapp-remove YouTube
    omarchy-webapp-remove Zoom
    omarchy-webapp-install Instagram https://www.instagram.com/direct/inbox/ https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/png/instagram.png
    omarchy-webapp-install Messenger https://www.messenger.com/ https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/png/facebook-messenger.png
    omarchy-webapp-install "Keep Notes" https://keep.google.com/ https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/png/google-keep.png
    print_success "WebApps cleanup completed."
  else
    echo -e "${GREEN}Skipping WebApps removal.${NC}"
  fi
}

install_themes_setup() {
  local skip_confirm="$1"
  if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Setup Omarchy themes?"; then
    /bin/bash ~/dotfiles/ThemeSetup.sh
  else
    echo -e "${GREEN}Skipping themes setup.${NC}"
  fi
}

install_plugins_setup() {
  local skip_confirm="$1"
  if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Setup Omarchy plugins?"; then
    omarchy plugin add https://github.com/BibekBhusal0/omarchy-better-menu.git --enable --yes
    omarchy plugin add https://github.com/onlyVishesh/omarchy-power-manager.git --enable --yes
    omarchy plugin add https://github.com/SirJul1337/omarchy-lock-explorer.git --enable --yes
    \cp -r "$HOME/dotfiles/extras/poipoi.notifications/" "$HOME/.config/omarchy/plugins/"
    \cp -r "$HOME/dotfiles/extras/poipoi.omawall/" "$HOME/.config/omarchy/plugins/"
    \cp -r "$HOME/dotfiles/extras/poipoi.workspaces/" "$HOME/.config/omarchy/plugins/"
    sudo tee ~/.config/omarchy/hooks/post-update.d/update-plugins.hook  >/dev/null <<'EOF'
#!/bin/bash
omarchy plugin update --yes
EOF
    sudo chmod a+x ~/.config/omarchy/hooks/post-update.d/update-plugins.hook
    print_success "Plugins will now be updated along Omarchy."
    print_success "Use omarchy-shell lock explore to configure Lockscreen!"
  else
    echo -e "${GREEN}Skipping plugins setup.${NC}"
  fi
}

install_stow_config() {
  local skip_confirm="$1"
  if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Run stow install script and reload Hyprland?"; then
    /bin/bash ~/dotfiles/stow.sh
  else
    echo -e "${GREEN}Skipping stow config.${NC}"
  fi
}

install_voxtype_setup() {
  local skip_confirm="$1"
  local config="$HOME/.config/voxtype/config.toml"
  if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Setup Voxtype dictation (English/French, 1.6 GB model)?"; then
    # Link our config first: the installer downloads the model it names
    mkdir -p "$HOME/.config/voxtype"
    if [[ -f "$config" && ! "$config" -ef "$HOME/dotfiles/voxtype/.config/voxtype/config.toml" ]]; then
      mv "$config" "$config.bak"
    fi
    if ! stow -d "$HOME/dotfiles" -t "$HOME" --restow voxtype; then
      print_error "Failed to link the Voxtype config"
      return 1
    fi
    if ! omarchy-install-dictation-voxtype || ! command -v voxtype >/dev/null; then
      print_error "Voxtype was not installed"
      return 1
    fi
    # Silence filter (stops Whisper inventing text on empty recordings)
    voxtype setup vad || print_error "Failed to download the VAD model"
    if omarchy-hw-vulkan; then
      sudo voxtype setup gpu --enable || print_error "Failed to enable GPU acceleration"
      systemctl --user restart voxtype
    fi
  else
    echo -e "${GREEN}Skipping Voxtype setup.${NC}"
  fi
}

install_extras_setup() {
  local skip_confirm="$1"
  if [[ "$skip_confirm" == "--yes" ]] || confirm_action "Install extra essential programs now? (Floorp, VLC, EasyEffects...)"; then
    yay -S --noconfirm --needed vlc vlc-plugins-all floorp-bin opera easyeffects lsp-plugins calf libdeep_filter_ladspa-bin qbittorrent ookla-speedtest-bin
    set_filetypes_vid
  else
    echo -e "${GREEN}Skipping extras.${NC}"
  fi
}

set_filetypes_vid() {
  xdg-mime default vlc.desktop video/mp4
  xdg-mime default vlc.desktop video/x-msvideo
  xdg-mime default vlc.desktop video/x-matroska
  xdg-mime default vlc.desktop video/x-flv
  xdg-mime default vlc.desktop video/x-ms-wmv
  xdg-mime default vlc.desktop video/mpeg
  xdg-mime default vlc.desktop video/ogg
  xdg-mime default vlc.desktop video/webm
  xdg-mime default vlc.desktop video/quicktime
  xdg-mime default vlc.desktop video/3gpp
  xdg-mime default vlc.desktop video/3gpp2
  xdg-mime default vlc.desktop video/x-ms-asf
  xdg-mime default vlc.desktop video/x-ogm+ogg
  xdg-mime default vlc.desktop video/x-theora+ogg
  xdg-mime default vlc.desktop application/ogg
}

# Menu functions
show_main_menu() {
  clear
  print_header

  echo "Choose an option:"
  echo "1. Interactive Install (all modules)"
  echo "2. Selective Install (choose modules)"
  echo "3. Exit"
  echo

  local choice
  read -rn 1 -s choice
  echo "$choice"

  case $choice in
  1) full_install ;;
  2) selective_install ;;
  3) clear && exit 0 ;;
  q) clear && exit 0 ;;
  *)
    echo -e "${RED}Invalid choice. Please try again.${NC}"
    sleep 1
    show_main_menu
    ;;
  esac
}

full_install() {
  clear
  print_header

  echo -e "${YELLOW}Full Install will run applicable modules (skipping already configured ones):${NC}"

  # Check which modules are applicable and display all with proper numbering
  local applicable_modules=()
  local applicable_names=()

  for i in "${!MODULES[@]}"; do
    local skip_reason=""
    case "${MODULES[$i]}" in
    "shell_setup")
      [[ "$SHELL" == "/usr/bin/zsh" ]] && skip_reason="Zsh already default shell"
      ;;
    "sddm_setup")
      [[ ! -f /etc/sddm.conf.d/autologin.conf ]] && skip_reason="SDDM autologin not found"
      ;;
    "layout_setup")
      localectl status | grep ergol &>/dev/null && skip_reason="Ergo-L layout already set"
      ;;
    "remote_luks")
      [[ -f /etc/mkinitcpio.conf.d/zz-remote-luks.conf ]] && skip_reason="Remote unlock already configured"
      ;;
    "neovim_config")
      [[ -f ~/.config/nvim/lua/plugins/yazi.lua && -f ~/.luarocks/lib/lua/5.1/lua-utf8.so ]] && skip_reason="Neovim config and luautf8 already installed"
      ;;
    "boot_menu_timeout")
      grep -qx 'timeout menu-hidden' /boot/loader/loader.conf 2>/dev/null && skip_reason="Boot menu already hidden"
      ;;
    "ssh_service")
      systemctl is-active --quiet sshd.service 2>/dev/null && skip_reason="SSHD service already running"
      ;;
    "ssh_keys")
      [[ -f ~/.ssh/id_rsa.pub ]] && skip_reason="SSH key already exists"
      ;;
    "git_config")
      [[ -n "$(git config --global user.name 2>/dev/null)" ]] && skip_reason="Git config already set"
      ;;
    "kanata_setup")
      systemctl --user is-active --quiet kanata.service 2>/dev/null && skip_reason="Kanata service already running"
      ;;
    "vesktop_setup")
      [[ -f /usr/bin/vesktop ]] && skip_reason="Vesktop already installed"
      ;;
    "spicetify_setup")
      [[ -f "$HOME/.spicetify/spicetify" ]] && skip_reason="Spicetify already set up"
      ;;
    "themes_setup")
      [[ -d ~/.config/omarchy/themes/tokyoled ]] && skip_reason="Omarchy themes already installed"
      ;;
    "plugins_setup")
      [[ -d ~/.config/omarchy/plugins/bibek.menu ]] && skip_reason="Omarchy plugins already installed"
      ;;
    "voxtype_setup")
      command -v voxtype >/dev/null && [[ -f ~/.local/share/voxtype/models/ggml-large-v3-turbo.bin ]] && skip_reason="Voxtype already set up"
      ;;
    "webapps_cleanup")
      [[ ! -f /home/poipoi/.local/share/applications/Basecamp.desktop ]] && skip_reason="Webapps already cleaned up"
      ;;
    esac

    if [[ -z "$skip_reason" ]]; then
      applicable_modules+=("${MODULES[$i]}")
      applicable_names+=("${MODULE_NAMES[$i]}")
      echo -e "$((i + 1)). ${MODULE_NAMES[$i]} ${GREEN}(will run)${NC}"
    else
      echo -e "$((i + 1)). ${MODULE_NAMES[$i]} ${YELLOW}(skipped: $skip_reason)${NC}"
    fi
  done

  if [[ ${#applicable_modules[@]} -eq 0 ]]; then
    echo
    echo -e "${GREEN}All modules are already configured!${NC}"
    sleep 1
    show_main_menu
    return
  fi

  echo

  if confirm_action "Proceed with full install?"; then

    for i in "${!applicable_modules[@]}"; do
      echo -e "${BLUE}Running: ${applicable_names[$i]}${NC}"
      "install_${applicable_modules[$i]}"
    done

    finish_install
  else
    show_main_menu
  fi
}

selective_install() {
  # Simple toggle menu
  local selected=()
  local module_status=()

  for i in "${!MODULE_NAMES[@]}"; do
    module_status[i]="[ ]"
  done

  while true; do
    clear
    print_header
    echo -e "${YELLOW}Select modules to install (press ${RED}number/letter ${YELLOW}to toggle, ${RED}enter ${YELLOW}to proceed, ${RED}q ${YELLOW}to go back):${NC}"
    echo

    for i in "${!MODULE_NAMES[@]}"; do
      local display_num
      if [[ $i -lt 9 ]]; then
        display_num="$((i + 1))"
      else
        case $i in
        9) display_num="0" ;;
        10) display_num="a" ;;
        11) display_num="b" ;;
        12) display_num="c" ;;
        13) display_num="d" ;;
        14) display_num="e" ;;
        15) display_num="f" ;;
        16) display_num="g" ;;
        17) display_num="h" ;;
        18) display_num="i" ;;
        19) display_num="j" ;;
        20) display_num="k" ;;
        esac
      fi
      echo "$display_num. ${module_status[$i]} ${MODULE_NAMES[$i]}"
    done
    echo
    echo -e "${GREEN}Selected: ${#selected[@]}${NC}"
    echo

    local key
    read -rn 1 -s key

    if [[ $key == "" ]]; then
      break
    elif [[ $key == "q" ]]; then
      show_main_menu
      return
    elif [[ $key =~ [0-9] || $key =~ [a-z] ]]; then
      local index
      if [[ $key =~ [1-9] ]]; then
        index=$((key - 1))
      else
        case $key in
        0) index=9 ;;
        a) index=10 ;;
        b) index=11 ;;
        c) index=12 ;;
        d) index=13 ;;
        e) index=14 ;;
        f) index=15 ;;
        g) index=16 ;;
        h) index=17 ;;
        i) index=18 ;;
        j) index=19 ;;
        k) index=20 ;;
        esac
      fi
      if [[ $index -ge 0 && $index -lt ${#MODULE_NAMES[@]} ]]; then
        if [[ "${module_status[$index]}" == "[ ]" ]]; then
          module_status[index]="[X]"
          selected+=("$index")
        else
          module_status[index]="[ ]"
          tmp=()
          for i in "${selected[@]}"; do
            [[ "$i" != "$index" ]] && tmp+=("$i")
          done
          selected=("${tmp[@]}")
        fi
      fi
    fi
  done

  if [[ ${#selected[@]} -eq 0 ]]; then
    echo -e "${RED}No modules selected.${NC}"
    sleep 1
    show_main_menu
    return
  fi

  echo
  echo -e "${YELLOW}Selected modules:${NC}"
  for idx in "${selected[@]}"; do
    echo "- ${MODULE_NAMES[$idx]}"
  done
  echo

  if confirm_action "Proceed with selective install?"; then
    for idx in "${selected[@]}"; do
      echo -e "${BLUE}Running: ${MODULE_NAMES[$idx]}${NC}"
      "install_${MODULES[$idx]}" --yes
    done

    finish_install
  else
    show_main_menu
  fi
}

finish_install() {
  if [[ -n "$boot_rebuild_needed" ]]; then
    echo
    echo -e "${GREEN}Rebuilding boot images...${NC}"
    echo
    if ! sudo omarchy-boot-rebuild; then
      print_error "Boot image rebuild failed. Fix it before rebooting."
      return 1
    fi
  fi

  echo
  echo -e "${GREEN}Installation complete!${NC}"
  echo -e "${YELLOW}You may need to reload your shell or restart services.${NC}"

  if [[ -n "$shell_setup_exists" ]]; then
    if confirm_action "Reload zsh now?" "y"; then
      clear
      zsh
    else
      echo -e "${GREEN}Please run ${RED}zsh ${GREEN}manually to apply changes.${NC}"
      exit 0
    fi
  fi
}

show_main_menu
