#!/bin/bash
set ${SET_X:+-x} -euo pipefail

# Logs
log() { echo "=== $* ==="; }

# ── COPR Repos ─────────────────────────────────────────────────────────────────
log "Enabling COPR repos..."
COPR_REPOS=(
  yalter/niri
  duxlabs/dms
  duxlabs/dux-repo
  ulysg/xwayland-satellite
  gaanee/libfprint-elanmoc2
  deltacopy/darkly
  amaranth/homebrew
  scottames/ghostty
)

for repo in "${COPR_REPOS[@]}"; do
  dnf5 -y copr enable "$repo"
done

# ── Terra Repo ─────────────────────────────────────────────────────────────────
log "Adding Terra repo..."
curl -fsSL https://github.com/terrapkg/subatomic-repos/raw/main/terra.repo \
  -o /etc/yum.repos.d/terra.repo

dnf5 -y config-manager setopt \
  'copr:copr.fedorainfracloud.org:yalter:niri.priority=1' \
  'copr:copr.fedorainfracloud.org:scottames:ghostty.priority=1' \
  'copr:copr.fedorainfracloud.org:ulysg:xwayland-satellite.priority=1' \
  'copr:copr.fedorainfracloud.org:deltacopy:darkly.priority=1' \
  'copr:copr.fedorainfracloud.org:duxlabs:dux-repo.priority=1' \
  'copr:copr.fedorainfracloud.org:duxlabs:dux-repo.excludepkgs=ghostty' \
  'terra.enabled=1' \
  'terra*.priority=2'

# ── Packages ───────────────────────────────────────────────────────────────────
PKGS=(
  # Hardware
  asusctl
  adb-enhanced
  libfprint-elanmoc2
  fprintd
  fprintd-pam

  # Niri WM
  niri
  iio-niri
  xwayland-satellite
  xdg-desktop-portal-gnome

  # Dux Desktop
  dms
  dms-cli
  dux-qt-base
  dux-gop
  dux-icons
  dux-search
  dux-greeter
  #dux-files
  #dux-calendar
  ffmpegthumbnailer
  matugen
  quickshell
  adw-gtk3-theme
  darkly
  darkly-qt5
  darkly-qt6
  nwg-look
  qt6ct
  qt5ct
  cava
  gammastep
  cups-pk-helper
  khal
  #wl-mirror
  greetd
  oo7-cli
  pam_oo7

  # Terminal
  ghostty

  # Addons
  #scrcpy
  brew-proxy
  brew-proxy-selinux

  # Fonts & themes
  material-symbols-fonts
  papirus-icon-theme
)

# ── Install ────────────────────────────────────────────────────────────────────
log "Removing packages before reinstall..."
dnf5 -y remove --no-autoremove libfprint

log "Installing packages..."
dnf5 install -y --setopt=install_weak_deps=False "${PKGS[@]}"

log "Cleaning up..."
dnf5 clean all
