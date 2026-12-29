#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
version=$(tr -d '[:space:]' < "$repo_root/VERSION")
out=${1:-"$repo_root/build/store/wallpaperengine-kde-$version.zip"}
out_dir=$(dirname -- "$out")
mkdir -p -- "$out_dir"
out=$(cd -- "$out_dir" && pwd -P)/$(basename -- "$out")

stage=$(mktemp -d "${TMPDIR:-/tmp}/wallpaperengine-kde-store-package.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT

cp -a "$repo_root/plugin/." "$stage/"
sed "s/@PROJECT_VERSION@/$version/g" \
    "$repo_root/plugin/metadata.json.in" > "$stage/metadata.json"
rm -f -- "$stage/metadata.json.in" "$stage/metadata.desktop.in"
cp "$repo_root/LICENSE" "$stage/LICENSE"
cp "$repo_root/store/README.md" "$stage/README.md"
mkdir -p -- "$stage/contents/scripts" "$stage/contents/ui"
cp "$repo_root/store/package/contents/scripts/setup.sh" "$stage/contents/scripts/setup.sh"
cp "$repo_root/store/package/contents/scripts/uninstall.sh" "$stage/contents/scripts/uninstall.sh"
cp "$repo_root/store/package/contents/ui/main.qml" "$stage/contents/ui/main.qml"
cp "$repo_root/store/package/contents/ui/config.qml" "$stage/contents/ui/config.qml"

python3 - "$stage" "$out" <<'PY'
from pathlib import Path
import sys
from zipfile import ZIP_DEFLATED, ZipFile

source = Path(sys.argv[1])
archive = Path(sys.argv[2])
with ZipFile(archive, "w", compression=ZIP_DEFLATED, compresslevel=9) as output:
    for path in sorted(source.rglob("*")):
        if path.is_file():
            output.write(path, path.relative_to(source).as_posix())
PY

echo "Created KDE Store KPackage: $out"
du -h -- "$out"
sha256sum -- "$out"
