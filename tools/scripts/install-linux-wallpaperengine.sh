#!/usr/bin/env bash
set -euo pipefail

# Keep this separate from Steam's assets: this installs the open-source
# renderer executable used by the Plasma wallpaper plugin.
repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
data_home=${XDG_DATA_HOME:-"$HOME/.local/share"}
engine_version=$(tr -d '[:space:]' < "$repo_root/ENGINE_VERSION")
engine_root="$data_home/wallpaperengine-kde/engine-v$engine_version"
engine_binary="$engine_root/linux-wallpaperengine"
engine_url="https://github.com/WallpaperEngineLover/linux-wallpaperengine-kde/releases/download/v$engine_version/linux-wallpaperengine-kde-portable-x86_64.tar.gz"
engine_sha256=$(tr -d '[:space:]' < "$repo_root/ENGINE_SHA256")

engine_is_available() {
    [[ -x "$1" && -f "$1" ]]
}

# Prefer the pinned engine owned by this plugin. A WE Manager/system copy may
# change independently and expose a different CLI; use it only as a fallback
# on systems where this portable build cannot run.
manager_binary="$data_home/linux-wallpaperengine-kde/linux-wallpaperengine"
user_binary="$HOME/.local/bin/linux-wallpaperengine"
path_binary=$(command -v linux-wallpaperengine 2>/dev/null || true)
if engine_is_available "$engine_binary"; then
    echo "Using the plugin's linux-wallpaperengine $engine_version."
    exit 0
fi

use_external_fallback() {
    if engine_is_available "$manager_binary"; then
        echo "Using WE Manager's linux-wallpaperengine as a platform fallback at $manager_binary."
        exit 0
    fi
    if engine_is_available "$user_binary"; then
        echo "Using the user-installed linux-wallpaperengine as a platform fallback at $user_binary."
        exit 0
    fi
    if [[ -n "$path_binary" ]] && engine_is_available "$path_binary"; then
        echo "Using the system linux-wallpaperengine as a platform fallback at $path_binary."
        exit 0
    fi
    return 1
}

machine=$(uname -m)
if [[ "$machine" != 'x86_64' && "$machine" != 'amd64' ]]; then
    use_external_fallback && exit 0
    echo "No linux-wallpaperengine was found; the automatic portable engine is x86_64 only (detected $machine)." >&2
    echo 'A native linux-wallpaperengine package is needed on this architecture before installing the plugin.' >&2
    exit 1
fi

glibc_version=$(getconf GNU_LIBC_VERSION 2>/dev/null | awk '{print $2}')
if [[ -z "$glibc_version" ]]; then
    use_external_fallback && exit 0
    echo 'Could not determine the system glibc version needed by the portable engine.' >&2
    exit 1
fi
IFS=. read -r glibc_major glibc_minor _ <<< "$glibc_version"
if (( glibc_major < 2 || (glibc_major == 2 && glibc_minor < 35) )); then
    use_external_fallback && exit 0
    echo "The portable engine needs glibc 2.35 or newer (detected $glibc_version)." >&2
    echo 'A compatible native linux-wallpaperengine build is needed before installing the plugin.' >&2
    exit 1
fi

mkdir -p -- "$data_home/wallpaperengine-kde"
stage=$(mktemp -d "$data_home/wallpaperengine-kde/.engine-install.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT
archive="$repo_root/tools/vendor/linux-wallpaperengine-kde-portable-x86_64.tar.gz"
if [[ -f "$archive" ]]; then
    echo 'Using the engine archive included in this install bundle.'
else
    archive="$stage/engine.tar.gz"
    if command -v curl >/dev/null 2>&1; then
        downloader=(curl --fail --location --retry 3 --output)
    elif command -v wget >/dev/null 2>&1; then
        downloader=(wget --tries=3 --output-document)
    else
        echo 'Install curl or wget to download the open-source Scene engine.' >&2
        exit 1
    fi
    echo "Downloading linux-wallpaperengine $engine_version (the Scene renderer used by this Plasma plugin)…"
    "${downloader[@]}" "$archive" "$engine_url"
fi
extract="$stage/extracted"
mkdir -p -- "$extract"

printf '%s  %s\n' "$engine_sha256" "$archive" | sha256sum --check --status || {
    echo 'The downloaded linux-wallpaperengine archive failed SHA-256 verification.' >&2
    exit 1
}
tar --extract --gzip --file "$archive" --directory "$extract" \
    --strip-components=1 --no-same-owner --no-same-permissions
if ! engine_is_available "$extract/linux-wallpaperengine"; then
    echo 'The verified engine archive did not contain an executable linux-wallpaperengine.' >&2
    exit 1
fi

# Keep the versioned destination separate from WE Manager's mutable install.
if [[ -e "$engine_root" ]]; then
    echo "Refusing to replace an existing engine directory without an executable: $engine_root" >&2
    exit 1
fi
mv -- "$extract" "$engine_root"
echo "Installed linux-wallpaperengine $engine_version for the Plasma plugin at $engine_binary."
