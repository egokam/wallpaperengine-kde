#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
data_home=${XDG_DATA_HOME:-"$HOME/.local/share"}
config_home=${XDG_CONFIG_HOME:-"$HOME/.config"}
plugin_id='com.github.egokam.wallpaperEngineKde'
qml_rel='lib/qml/com/github/egokam/wallpaperEngineKde'
qml_dir="$HOME/.local/$qml_rel"
plugin_dir="$data_home/plasma/wallpapers/$plugin_id"
env_file="$config_home/plasma-workspace/env/wallpaperengine-kde.sh"
assets_zip_url=$(tr -d '[:space:]' < "$repo_root/ASSETS_URL")
assets_arg=''
projects_arg=''
no_deps=0
uninstall=0

usage() {
    cat <<'EOF'
Usage: ./install.sh [options]

Build and install WallpaperEngine KDE into the current user's Plasma 6 setup.

Options:
  --assets-dir DIR    Use an existing local Wallpaper Engine assets directory
  --projects-dir DIR  Use a folder containing local wallpaper project folders
  --no-deps           Skip package-manager dependency installation
  --uninstall         Remove this plugin and its QML module; keep user data
                      and the shared linux-wallpaperengine runtime
  -h, --help          Show this help
EOF
}

while (($#)); do
    case "$1" in
        --assets-dir)
            (($# >= 2)) || { echo 'Missing value for --assets-dir' >&2; exit 2; }
            assets_arg=$2
            shift 2
            ;;
        --projects-dir)
            (($# >= 2)) || { echo 'Missing value for --projects-dir' >&2; exit 2; }
            projects_arg=$2
            shift 2
            ;;
        --no-deps) no_deps=1; shift ;;
        --uninstall) uninstall=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
done

write_path_setting() {
    local setting=$1
    local path=$2
    local dir="$config_home/wallpaperengine-kde"
    mkdir -p "$dir"
    local tmp="$dir/.$setting.tmp.$$"
    printf '%s\n' "$path" > "$tmp"
    chmod 600 "$tmp"
    mv -f -- "$tmp" "$dir/$setting"
}

if ((uninstall)); then
    rm -rf -- "$plugin_dir" "$qml_dir"
    if [[ -f "$env_file" ]] && grep -q '^# Managed by wallpaperengine-kde installer$' "$env_file"; then
        rm -f -- "$env_file"
    fi
    echo 'Removed the WallpaperEngine KDE plugin. The shared engine, projects, assets, and saved paths were kept.'
    exit 0
fi

if ! command -v plasmashell >/dev/null 2>&1; then
    echo 'plasmashell was not found. Install KDE Plasma 6 before installing this plugin.' >&2
    exit 1
fi
plasma_version=$(plasmashell --version 2>&1 | sed -nE 's/.* ([0-9]+\.[0-9]+(\.[0-9]+)?).*/\1/p' | head -n 1)
if [[ -z "$plasma_version" || "${plasma_version%%.*}" != 6 ]]; then
    echo "This build requires KDE Plasma 6; detected '${plasma_version:-unknown}'." >&2
    exit 1
fi
echo "Detected KDE Plasma $plasma_version."

as_root() {
    if ((EUID == 0)); then
        "$@"
    elif command -v sudo >/dev/null 2>&1; then
        sudo "$@"
    elif command -v pkexec >/dev/null 2>&1; then
        pkexec "$@"
    else
        echo 'Installing system build dependencies needs administrator privileges; run as root or install sudo/pkexec.' >&2
        return 1
    fi
}

install_dependencies() {
    if command -v pacman >/dev/null 2>&1; then
        echo 'Arch Linux requires a full system sync for supported package upgrades; pacman will review and apply system updates along with these dependencies.'
        as_root pacman -Syu --needed \
            base-devel git clang cmake ninja curl unzip extra-cmake-modules vulkan-headers \
            plasma-workspace plasma5support kwindowsystem libplasma plasma-activities \
            kconfig kcoreaddons kpackage knotifications kcrash kglobalaccel ki18n kxmlgui \
            fontconfig qt6-base qt6-declarative qt6-webchannel qt6-webengine mpv lz4 \
            freetype2 libpulse libglvnd mesa vulkan-icd-loader
    elif command -v apt-get >/dev/null 2>&1; then
        as_root apt-get update
        as_root apt-get install -y \
            git clang cmake ninja-build curl unzip extra-cmake-modules pkg-config libvulkan-dev \
            libkf6package-dev libkf6config-dev libkf6notifications-dev libkf6crash-dev \
            libkf6globalaccel-dev libkf6i18n-dev libkf6xmlgui-dev libplasma-dev \
            libplasmaactivities-dev plasma-workspace-dev qt6-base-dev qt6-base-private-dev \
            qt6-declarative-dev qml6-module-qt-labs-platform qt6-webchannel-dev qt6-webengine-dev libmpv-dev liblz4-dev \
            libfreetype-dev libfontconfig-dev libpulse-dev libegl-dev libgl-dev libgbm-dev
    elif command -v dnf >/dev/null 2>&1; then
        as_root dnf install -y \
            git clang cmake ninja-build curl unzip extra-cmake-modules vulkan-headers vulkan-loader-devel \
            plasma-workspace plasma5support kf6-kwindowsystem-devel libplasma-devel \
            plasma-activities-devel kf6-kpackage-devel kf6-kconfig-devel \
            kf6-knotifications-devel kf6-kcrash-devel kf6-kglobalaccel-devel \
            kf6-ki18n-devel kf6-kxmlgui-devel qt6-qtbase-devel qt6-qtbase-private-devel \
            qt6-qtdeclarative-devel qt6-qtwebchannel-devel qt6-qtwebengine-devel \
            mpv-devel lz4-devel freetype-devel fontconfig-devel pulseaudio-libs-devel \
            mesa-libGL-devel libglvnd-devel libgbm-devel pkgconf-pkg-config
    else
        echo 'No supported package manager found (pacman, apt-get, or dnf).' >&2
        echo 'Install the build dependencies listed in README.md and rerun with --no-deps.' >&2
        exit 1
    fi
}

if ((!no_deps)); then
    install_dependencies
fi

if [[ ! -f "$repo_root/src/backend_scene/CMakeLists.txt" ]]; then
    if git -C "$repo_root" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        git -C "$repo_root" submodule update --init --recursive
    else
        echo 'The scene renderer source is missing. Clone the repository with --recurse-submodules.' >&2
        exit 1
    fi
fi
if [[ ! -f "$repo_root/src/backend_scene/CMakeLists.txt" ]]; then
    echo 'Could not find the bundled Scene renderer source.' >&2
    exit 1
fi

# The Plasma package controls the renderer, but Scene rendering is performed
# by the open-source linux-wallpaperengine process. Install the pinned build
# beside this plugin's user data to keep its command-line interface stable;
# the installer uses a system/WE Manager copy only as a platform fallback.
bash "$repo_root/tools/scripts/install-linux-wallpaperengine.sh"

install_assets_zip() (
    set -euo pipefail
    local stage archive extracted assets_source assets_target
    stage=$(mktemp -d "$data_home/wallpaperengine-kde/.assets-download.XXXXXX")
    trap 'rm -rf -- "$stage"' EXIT
    archive="$stage/assets.zip"
    extracted="$stage/extracted"
    assets_target="$data_home/wallpaperengine-kde/assets"

    if ! curl --fail --location --retry 2 --connect-timeout 15 --max-time 600 \
        --silent --show-error --output "$archive" "$assets_zip_url"; then
        echo "Could not download shared assets from $assets_zip_url; checking local Steam/WE Manager paths instead." >&2
        return 1
    fi
    if ! unzip -tq "$archive" >/dev/null; then
        echo 'The shared-assets download is not a valid ZIP archive.' >&2
        return 1
    fi
    if ! unzip -Z1 "$archive" | awk '
        {
            path = $0
            gsub(/\\/, "/", path)
            if (substr(path, 1, 1) == "/" || path ~ /^[[:alpha:]]:/) exit 1
            count = split(path, parts, "/")
            for (i = 1; i <= count; ++i) if (parts[i] == "..") exit 1
        }
    '; then
        echo 'The shared-assets ZIP contains an unsafe path; refusing to extract it.' >&2
        return 1
    fi
    mkdir -p -- "$extracted"
    if ! unzip -q "$archive" -d "$extracted"; then
        echo 'Could not extract the shared-assets ZIP.' >&2
        return 1
    fi
    if find "$extracted" -type l -print -quit | grep -q .; then
        echo 'The shared-assets ZIP contains symbolic links; refusing to install it.' >&2
        return 1
    fi

    if [[ -d "$extracted/materials" ]]; then
        assets_source=$extracted
    elif [[ -d "$extracted/assets/materials" ]]; then
        assets_source="$extracted/assets"
    else
        echo 'The shared-assets ZIP must contain materials/ or assets/materials/.' >&2
        return 1
    fi

    if ! cp --archive --no-clobber -- "$assets_source/." "$assets_target/"; then
        echo "Could not copy the downloaded assets into $assets_target." >&2
        return 1
    fi
    if ! write_path_setting assets-path "$(realpath -e -- "$assets_target")"; then
        echo 'Could not save the downloaded assets path.' >&2
        return 1
    fi
    echo "Downloaded and installed shared assets from $assets_zip_url."
)

mkdir -p "$data_home/wallpaperengine-kde/projects" "$data_home/wallpaperengine-kde/assets"
assets_found=0

if [[ -n "$assets_arg" ]]; then
    assets_path=$(realpath -e -- "$assets_arg")
    if [[ ! -d "$assets_path/materials" ]]; then
        echo "'$assets_path' does not look like a Wallpaper Engine assets directory (materials/ is missing)." >&2
        exit 1
    fi
    write_path_setting assets-path "$assets_path"
    assets_found=1
elif [[ -d "$repo_root/assets/materials" ]]; then
    local_assets=$(realpath -e -- "$repo_root/assets")
    assets_path=$(realpath -e -- "$data_home/wallpaperengine-kde/assets")
    if [[ "$local_assets" != "$assets_path" ]]; then
        cp --archive --no-clobber -- "$local_assets/." "$assets_path/"
        echo "Copied local shared assets from $local_assets to $assets_path."
    fi
    write_path_setting assets-path "$assets_path"
    assets_found=1
else
    # Discover existing user/Steam installations without copying or linking them.
    candidates=(
        "$data_home/linux-wallpaperengine-kde/assets"
        "$data_home/Steam/steamapps/common/wallpaper_engine/assets"
        "$HOME/.local/share/Steam/steamapps/common/wallpaper_engine/assets"
        "$HOME/.steam/steam/steamapps/common/wallpaper_engine/assets"
        "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps/common/wallpaper_engine/assets"
        "$data_home/wallpaperengine-kde/assets"
    )
    for candidate in "${candidates[@]}"; do
        if [[ -d "$candidate/materials" ]]; then
            write_path_setting assets-path "$(realpath -e -- "$candidate")"
            assets_found=1
            break
        elif [[ -L "$candidate" && ! -e "$candidate" ]]; then
            echo "Ignoring broken Wallpaper Engine assets link: $candidate -> $(readlink -- "$candidate")" >&2
        fi
    done
fi

if ((!assets_found)) && [[ -n "$assets_zip_url" ]]; then
    if command -v curl >/dev/null 2>&1 && command -v unzip >/dev/null 2>&1; then
        install_assets_zip || true
    else
        echo 'curl and unzip are required to download the configured shared-assets ZIP.' >&2
    fi
fi

if [[ -n "$projects_arg" ]]; then
    projects_path=$(realpath -e -- "$projects_arg")
    [[ -d "$projects_path" ]] || { echo "Not a directory: $projects_path" >&2; exit 1; }
    write_path_setting projects-path "$projects_path"
else
    while IFS= read -r -d '' candidate; do
        if find "$candidate" -mindepth 2 -maxdepth 2 -type f -name project.json -print -quit | grep -q .; then
            write_path_setting projects-path "$(realpath -e -- "$candidate")"
            break
        fi
    done < <(find "$HOME/Documents/wallpapers" -maxdepth 4 -type d \( -path '*/projects/myprojects' -o -path '*/projects/workshop' \) -print0 2>/dev/null)
fi

build_dir="$repo_root/build"
cmake -S "$repo_root" -B "$build_dir" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="$HOME/.local"
cmake --build "$build_dir" --parallel "$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)"
cmake --install "$build_dir"

mkdir -p "$(dirname -- "$env_file")"
if [[ -e "$env_file" ]] && ! grep -q '^# Managed by wallpaperengine-kde installer$' "$env_file"; then
    echo "Refusing to overwrite existing Plasma environment file: $env_file" >&2
    echo "Add $HOME/.local/lib/qml to QML_IMPORT_PATH manually." >&2
    exit 1
fi
cat > "$env_file" <<EOF
# Managed by wallpaperengine-kde installer
export QML_IMPORT_PATH="$HOME/.local/lib/qml\${QML_IMPORT_PATH:+:\$QML_IMPORT_PATH}"
EOF

if command -v systemctl >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then
    current_qml_path=$(systemctl --user show-environment | sed -n 's/^QML_IMPORT_PATH=//p' | head -n 1)
    case ":$current_qml_path:" in
        *":$HOME/.local/lib/qml:"*) ;;
        *)
            if [[ -n "$current_qml_path" ]]; then
                current_qml_path="$HOME/.local/lib/qml:$current_qml_path"
            else
                current_qml_path="$HOME/.local/lib/qml"
            fi
            systemctl --user set-environment "QML_IMPORT_PATH=$current_qml_path" || true
            ;;
    esac
fi

echo 'Installed the Plasma wallpaper plugin and its linux-wallpaperengine Scene backend.'
projects_path_saved=$(cat "$config_home/wallpaperengine-kde/projects-path" 2>/dev/null || true)
if [[ -n "$projects_path_saved" ]]; then
    echo "Project library: $projects_path_saved"
else
    echo 'Wallpaper folders: put each numbered project folder (containing project.json) here:'
    echo "  $data_home/Steam/steamapps/workshop/content/431960/"
    echo 'Then select that parent folder under Library in WallpaperEngine KDE.'
fi
assets_path_saved=$(cat "$config_home/wallpaperengine-kde/assets-path" 2>/dev/null || true)
if [[ -n "$assets_path_saved" ]]; then
    echo "Assets: $assets_path_saved"
else
    echo 'Assets: not found. Scene wallpapers need a valid assets folder containing materials/.'
    echo 'Install Wallpaper Engine through Steam or pass its local assets folder with --assets-dir.'
fi
echo 'Open Configure Desktop and Wallpaper → Wallpaper Type → WallpaperEngine KDE.'
echo 'Restart Plasma or log out and back in if the plugin does not appear immediately.'
