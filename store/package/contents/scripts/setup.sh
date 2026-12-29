#!/usr/bin/env bash
set -euo pipefail

repo_url='https://github.com/egokam/wallpaperengine-kde.git'

as_root() {
    if ((EUID == 0)); then
        "$@"
    elif command -v sudo >/dev/null 2>&1; then
        sudo "$@"
    else
        echo 'This setup needs sudo to install Git or build dependencies.' >&2
        exit 1
    fi
}

if ! command -v git >/dev/null 2>&1; then
    if command -v pacman >/dev/null 2>&1; then
        as_root pacman -S --needed git
    elif command -v apt-get >/dev/null 2>&1; then
        as_root apt-get update
        as_root apt-get install -y git
    elif command -v dnf >/dev/null 2>&1; then
        as_root dnf install -y git
    else
        echo 'Install Git, then run this setup script again.' >&2
        exit 1
    fi
fi

work_dir=$(mktemp -d "${TMPDIR:-/tmp}/wallpaperengine-kde-store.XXXXXX")
trap 'rm -rf -- "$work_dir"' EXIT

echo 'Downloading WallpaperEngine KDE source and its renderer submodule…'
git clone --depth 1 --recurse-submodules "$repo_url" "$work_dir/source"

echo 'Building and installing WallpaperEngine KDE…'
"$work_dir/source/install.sh"

echo
echo 'Setup finished. Restart Plasma or log out and back in, then select WallpaperEngine KDE.'
