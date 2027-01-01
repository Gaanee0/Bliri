#!/bin/bash
set ${SET_X:+-x} -euo pipefail

log() { echo "=== $* ==="; }

DNF_OPTS=(
  --setopt=max_parallel_downloads=20
  --setopt=fastestmirror=False
  --setopt=install_weak_deps=False
  --setopt=metadata_timer_sync=0
  --setopt=keepcache=False
  --setopt=countme=False
  --setopt=tsflags=nodocs
)

log "Enabling COPR repos and fetching Terra repo in parallel..."
COPR_REPOS=(
  yalter/niri
  duxlabs/dms
  duxlabs/dux-repo
  gaanee/libfprint-elanmoc2
  amaranth/homebrew
  scottames/ghostty
  # ulysg/xwayland-satellite
  # deltacopy/darkly
)

curl -fsSL --retry 3 --retry-all-errors --http2 --parallel --parallel-immediate \
  https://github.com/terrapkg/subatomic-repos/raw/main/terra.repo \
  -o /etc/yum.repos.d/terra.repo &
TERRA_PID=$!

PIDS=()
for repo in "${COPR_REPOS[@]}"; do
  dnf5 -y copr enable "$repo" &
  PIDS+=($!)
done

FAIL=0
for pid in "${PIDS[@]}" "$TERRA_PID"; do
  if ! wait "$pid"; then
    FAIL=1
  fi
done
if [[ $FAIL -ne 0 ]]; then
  log "ERROR: One or more repo operations failed."
  exit 1
fi

log "Applying repo priorities and exclusions..."
dnf5 -y config-manager setopt \
  'copr:copr.fedorainfracloud.org:yalter:niri.priority=1' \
  'copr:copr.fedorainfracloud.org:scottames:ghostty.priority=1' \
  'copr:copr.fedorainfracloud.org:ulysg:xwayland-satellite.priority=1' \
  'copr:copr.fedorainfracloud.org:deltacopy:darkly.priority=1' \
  'copr:copr.fedorainfracloud.org:duxlabs:dux-repo.priority=1' \
  'copr:copr.fedorainfracloud.org:duxlabs:dux-repo.excludepkgs=ghostty' \
  'terra.enabled=1' \
  'terra*.priority=2' \
  'terra*.excludepkgs=ghostty*'

PKGS=(
  # Hardware & fingerprint swap
  asusctl

  # Niri WM
  niri
  xwayland-satellite
  xdg-desktop-portal-gnome

  # Dux Desktop
  dms
  dux-icons
  dux-search
  dux-greeter
  dux-gop
  dux-qt-runtime
  ffmpegthumbnailer
  matugen
  adw-gtk3-theme
  darkly
  nwg-look
  qt6ct
  qt5ct
  cava
  gammastep
  cups-pk-helper
  pam_oo7

  # Terminal
  ghostty

  # Brew Security
  brew-proxy
  brew-proxy-selinux

  # Fonts & themes
  material-symbols-fonts
  papirus-icon-theme
)

log "Swapping libfprint for libfprint-elanmoc2..."
dnf5 -y "${DNF_OPTS[@]}" swap --allowerasing libfprint libfprint-elanmoc2

log "Installing packages..."
dnf5 -y "${DNF_OPTS[@]}" install "${PKGS[@]}"

log "Cleaning up caches and temporary metadata..."
rm -rf /var/cache/dnf5/* /var/cache/libdnf5/* /var/cache/dnf/* /tmp/*
