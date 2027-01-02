#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
version=$(tr -d '[:space:]' < "$repo_root/VERSION")
engine_version=$(tr -d '[:space:]' < "$repo_root/ENGINE_VERSION")
engine_archive='linux-wallpaperengine-kde-portable-x86_64.tar.gz'
engine_url="https://github.com/WallpaperEngineLover/linux-wallpaperengine-kde/releases/download/v$engine_version/$engine_archive"
engine_license_url="https://raw.githubusercontent.com/WallpaperEngineLover/linux-wallpaperengine-kde/v$engine_version/LICENSE"
engine_sha256=$(tr -d '[:space:]' < "$repo_root/ENGINE_SHA256")
out=${1:-"$repo_root/build/release/wallpaperengine-kde-$version-linux-x86_64.tar.gz"}
include_local_assets=1

if (($# > 1)); then
    echo 'Usage: make-install-bundle.sh [output-path|--exclude-local-assets]' >&2
    exit 2
fi
if [[ "${1:-}" == '--exclude-local-assets' ]]; then
    out="$repo_root/build/release/wallpaperengine-kde-$version-linux-x86_64.tar.gz"
    include_local_assets=0
elif [[ -n "${1:-}" ]]; then
    out=$1
fi

if ! command -v git >/dev/null 2>&1 || ! command -v curl >/dev/null 2>&1; then
    echo 'Building the install bundle requires Git and curl on the build machine.' >&2
    exit 1
fi
if ! git -C "$repo_root" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo 'Run this script from a Git checkout.' >&2
    exit 1
fi
git -C "$repo_root" submodule update --init --recursive
while IFS= read -r status; do
    if [[ "$status" == -* || "$status" == +* || "$status" == U* ]]; then
        echo "A submodule is not at the revision recorded by the checkout: $status" >&2
        exit 1
    fi
done < <(git -C "$repo_root" submodule status --recursive)

out_dir=$(dirname -- "$out")
mkdir -p -- "$out_dir"
out="$(cd -- "$out_dir" && pwd -P)/$(basename -- "$out")"
bundle_name="wallpaperengine-kde-$version"
stage=$(mktemp -d "${TMPDIR:-/tmp}/wek-install-bundle.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT
tree="$stage/$bundle_name"
mkdir -p -- "$tree/tools/vendor"

# Include tracked files from the complete recursive checkout, including the
# Scene submodule, plus non-ignored files added in the current working tree.
# The archive has no .git history, so end users need no Git.
{
    git -C "$repo_root" ls-files -z --recurse-submodules
    git -C "$repo_root" ls-files -z --others --exclude-standard
} | sort -zu | while IFS= read -r -d '' path; do
    # The shared assets are personal files, never part of the source archive.
    # The default local build below can add them as a separate private payload.
    [[ "$path" == 'assets' || "$path" == 'assets/'* ]] && continue
    if [[ -e "$repo_root/$path" || -L "$repo_root/$path" ]]; then
        printf '%s\0' "$path"
    fi
done | tar --create --directory="$repo_root" --null --files-from=- --file="$stage/source.tar"
tar --extract --file="$stage/source.tar" --directory="$tree"

if ((include_local_assets)) && [[ -d "$repo_root/assets/materials" ]]; then
    cp --archive --no-clobber -- "$repo_root/assets" "$tree/assets"
    echo 'Including the local assets/ folder in this locally built installer bundle.'
elif ((include_local_assets)); then
    echo 'No local assets/materials folder found; building the installer bundle without Steam assets.'
fi

echo "Downloading linux-wallpaperengine $engine_version for the install bundle…"
curl --fail --location --retry 3 --silent --show-error --output "$tree/tools/vendor/$engine_archive" "$engine_url"
printf '%s  %s\n' "$engine_sha256" "$tree/tools/vendor/$engine_archive" | sha256sum --check --status || {
    echo 'The engine archive failed SHA-256 verification.' >&2
    exit 1
}
curl --fail --location --retry 3 --silent --show-error \
    --output "$tree/tools/vendor/linux-wallpaperengine-kde-LICENSE" "$engine_license_url"
if ! grep -q 'GNU GENERAL PUBLIC LICENSE' "$tree/tools/vendor/linux-wallpaperengine-kde-LICENSE"; then
    echo 'The engine release did not provide its expected upstream license file.' >&2
    exit 1
fi
cat > "$tree/tools/vendor/linux-wallpaperengine-kde-NOTICE.txt" <<EOF
The bundled linux-wallpaperengine executable is from WallpaperEngineLover/linux-wallpaperengine-kde v$engine_version.
Upstream source: https://github.com/WallpaperEngineLover/linux-wallpaperengine-kde/tree/v$engine_version
Upstream license text: tools/vendor/linux-wallpaperengine-kde-LICENSE
Portable archive SHA-256: $engine_sha256
EOF

tar --create --gzip --file="$out" --directory="$(dirname -- "$tree")" "$bundle_name"
echo "Created single-download installer bundle: $out"
echo "Bundle size: $(du -h -- "$out" | cut -f1)"
sha256sum -- "$out"
