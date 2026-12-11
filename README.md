# MetroZeroQuickshell: MLBB-Inspired rice config for Niri (26.04) + Quickshell (Ubuntu 24.04 LTS ONLY)

A customized Niri + Quickshell config file inspired by the Mobile Legends: Bang Bang Metro Zero Event Theme for Ubuntu 22.04 to 26.10 LTS 

> **Scope:** This repository is for a Niri-based desktop. It does not include KDE Plasma or GNOME desktop configuration files.

## Included

- Niri compositor configuration
- Kitty terminal configuration
- Fuzzel launcher configuration
- Hyprpaper wallpaper configuration
- Quickshell bar, panels, widgets, HUDs, helpers, and wallpaper-carousel/picker configurations
- Neofetch and Fastfetch configuration
- Sour(s) icon theme and other included icon assets
- Included fonts and font licenses
- Wallpapers, themes, and visual assets
- Related user scripts and configuration files

## Requirements

The instructions below target **Ubuntu LTS**. Package availability can vary by Ubuntu release and enabled repositories.

### Core desktop components

| Component | Purpose |
| --- | --- |
| Niri | Wayland compositor |
| Quickshell | Desktop bar, panels, widgets, and wallpaper carousel |
| Kitty | Terminal |
| Fuzzel | Application launcher |
| Hyprpaper | Wallpaper daemon |
| Neofetch / Fastfetch | System information display |

Install Niri and Hyprpaper using packages or installation instructions compatible with your Ubuntu release. Do not assume that every component is available in the default Ubuntu 24.04 or 26.04 repositories.

### Install common Ubuntu dependencies

Enable the Ubuntu Universe repository if it is not already enabled, then install the common utilities used by a Wayland desktop and the repository's scripts:

```bash
sudo add-apt-repository universe
sudo apt update

sudo apt install -y \
  git curl wget ca-certificates \
  kitty fuzzel \
  wl-clipboard xwayland \
  xdg-desktop-portal xdg-desktop-portal-gtk \
  pipewire wireplumber pipewire-pulse \
  libnotify-bin mako-notifier \
  brightnessctl playerctl pavucontrol \
  imagemagick jq unzip zip \
  fontconfig
```

Some packages may already be installed. If your Ubuntu mirror does not provide a package, skip that package and install the corresponding component from its official project instructions.

### Install Quickshell on Ubuntu

Quickshell's Ubuntu installation instructions provide the DankLinux PPA:

```bash
sudo add-apt-repository ppa:avengemedia/danklinux
sudo apt update
sudo apt install quickshell
```

If none of them are found, build it from the actual source using CMake, Rust, and cargo

Optional Qt support packages may be needed depending on which QML modules the configuration uses:

```bash
sudo apt install -y \
  qml6-module-qt-labs-platform \
  qml6-module-qt-labs-settings \
  qml6-module-qt5compat-graphicaleffects \
  qml6-module-qtquick-effects \
  qt6-image-formats-plugins
```

Check the Quickshell version:

```bash
quickshell --version
```

This repository's Quickshell configuration may use additional QML modules or external commands. If Quickshell reports a missing QML import, install the matching Qt 6 module for your Ubuntu release.

### Hyprpaper, Niri, and Fastfetch

Install these from your distribution's package source when available, or follow their official project installation instructions. Package availability differs between Ubuntu releases:

- Niri: [Niri installation guide](https://github.com/niri-wm/niri/wiki/Getting-Started)
- Hyprpaper: [Hyprpaper project](https://github.com/hyprwm/hyprpaper)
- Fastfetch: [Fastfetch project](https://github.com/fastfetch-cli/fastfetch)

Neofetch can be installed from Ubuntu repositories if available:

```bash
sudo apt install neofetch
```
If Ubuntu 26.04

'''bash
sudo apt install fastfetch
'''

Move the neofetch config file into fastfetch 

'''
fastfetch -c neofetch
fastfetch --gen-config
'''

### Fonts, icons, themes, and wallpapers

The repository includes local assets. After cloning, you can install the included fonts for the current user:

```bash
mkdir -p ~/.local/share/fonts
find assets/fonts -type f \\( -iname '*.ttf' -o -iname '*.otf' \\) \
  -exec cp -n '{}' ~/.local/share/fonts/ \;

fc-cache -f
```

Install or apply icon themes and GTK themes through their respective theme directories and the settings supported by your desktop applications. The Sour(s) icon assets are included in the repository where present.

Wallpapers and Quickshell wallpaper-carousel assets are kept in the repository's asset/config directories. Review the paths in the relevant Quickshell and Hyprpaper configuration files and adjust them if your home directory differs.

## Installation

1. Install the system dependencies above.
2. Clone this repository:

   ```bash
   git clone https://github.com/TheWebpageExperimenter/MetroZeroQuickshell.git
   cd MetroZeroQuickshell
   ```

3. Review the repository structure and inspect the configuration paths before copying anything into your home directory.
4. Back up any existing configuration that would be replaced.
5. Copy or link only the components you want into their matching locations under `~/.config`, `~/.local/share`, or `~/.local/bin`.
6. Make the helper scripts executable when needed:

   ```bash
   find scripts -type f -name '*.sh' -exec chmod +x '{}' + 2>/dev/null
   ```

7. Log out and select the **Niri** session from your display manager, then log back in.

> **Important:** Do not blindly overwrite your entire `~/.config` directory. Merge the individual Niri, Kitty, Fuzzel, Hyprpaper, and Quickshell configurations after checking their contents. Update hard-coded paths, monitor settings, and command dependencies for your own machine.

## Verify the main components

Run these commands to check which programs are available:

```bash
niri --version
kitty --version
fuzzel --version
hyprpaper --version
quickshell --version
neofetch --version
```

A command that is not installed will report that it cannot be found; install that component before launching the related configuration.

## Notes

- This is a personal desktop configuration repository, not a complete Linux distribution or a one-click operating-system installer.
- Configurations may depend on external programs, QML modules, fonts, icon themes, and paths.
- Included fonts and third-party assets remain subject to their own licenses. Keep each asset's license file with the asset.
- No KDE Plasma or GNOME configuration is intended to be installed by this project.
- I always like Moonton and other projects and characters onto Mobile Legends Bang Bang Metro Zero Event

## Upstream documentation

- [Niri](https://github.com/niri-wm/niri)
- [Quickshell installation guide](https://quickshell.org/docs/v0.3.2/guide/install-setup/)
- [Kitty](https://sw.kovidgoyal.net/kitty/)
- [Fuzzel](https://codeberg.org/dnkl/fuzzel)
- [Hyprpaper](https://github.com/hyprwm/hyprpaper)
