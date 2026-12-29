#!/usr/bin/env bash
set -euo pipefail

home=${HOME:?HOME is not set}
data_home=${XDG_DATA_HOME:-"$home/.local/share"}
config_home=${XDG_CONFIG_HOME:-"$home/.config"}
plugin_id='com.github.egokam.wallpaperEngineKde'
plugin_dir="$data_home/plasma/wallpapers/$plugin_id"
qml_dir="$home/.local/lib/qml/com/github/egokam/wallpaperEngineKde"
env_file="$config_home/plasma-workspace/env/wallpaperengine-kde.sh"

rm -rf -- "$plugin_dir" "$qml_dir"
if [[ -f "$env_file" ]] && grep -q '^# Managed by wallpaperengine-kde installer$' "$env_file"; then
    rm -f -- "$env_file"
fi

echo 'Removed the plugin and its native QML module. Wallpaper projects, assets, and saved paths were kept.'
