# WallpaperEngine KDE

WallpaperEngine KDE is a native KDE Plasma 6 wallpaper plugin for locally available Wallpaper Engine projects. It builds a Vulkan Scene renderer and provides Web and Video backends inside the plugin. It does not launch Steam, Wine, or the Windows Wallpaper Engine application.

The plugin and renderer are open source under GPL-2.0. Wallpaper Engine's shared assets and community projects are separate copyrighted content and are not included in this repository or its installer.

## Supported wallpaper types

| Type | Backend | Requirements |
| --- | --- | --- |
| Scene | Native Vulkan renderer | A local shared `assets/` directory and a supported Scene project |
| Web | Qt WebEngine | A local Web project; some project-specific browser features may vary |
| Video | MPV, with Qt Multimedia fallback | A local video project or video file |

Application wallpapers that depend on a Windows executable are not supported. Scene compatibility depends on the features used by each project and the system's Vulkan driver.

## Install

The install script detects Plasma and builds the plugin and Scene renderer from their GPL-licensed source. It installs them into your user Plasma and Qt directories. It does not install or look for Steam as a prerequisite.

```sh
git clone --recurse-submodules https://github.com/egokam/wallpaperengine-kde.git
cd wallpaperengine-kde
./install.sh
```

The script installs build dependencies through `pacman`, `apt-get`, or `dnf` and may ask for `sudo`. To use dependencies already installed:

```sh
./install.sh --no-deps
```

You can pass existing local content paths during setup:

```sh
./install.sh --assets-dir /path/to/assets --projects-dir /path/to/projects
```

Arch Linux and Garuda Linux use `pacman`. Debian and Ubuntu use `apt-get`; Fedora uses `dnf`. The source requires Plasma 6 and Qt 6.7 or newer. Older Plasma 5 systems are not supported. Immutable Fedora variants that require `rpm-ostree` need their build dependencies installed through the distribution's supported method before using `--no-deps`.

After installation, open **Configure Desktop and Wallpaper → Wallpaper Type → WallpaperEngine KDE**. If the new type is not listed in the current session, restart Plasma or log out and back in so it loads the newly installed QML module.

## Add local wallpapers

If the installer does not detect an existing library, the default project library is:

```text
~/.local/share/wallpaperengine-kde/projects/
```

Put each wallpaper project folder directly inside this `projects/` folder. Each project folder
normally contains `project.json` and its wallpaper files. Numbered folders such as `1606988281`
are fine; the number is just the project ID. The layout should look like this:

```text
~/.local/share/wallpaperengine-kde/projects/
├── 1606988281/
│   ├── project.json
│   ├── preview.jpg
│   └── scene.pkg
└── 1628422339/
    ├── project.json
    ├── index.html
    └── assets/
```

In the wallpaper settings, use **Library** to select the **parent directory containing all the
project folders**. For the example above, select
`~/.local/share/wallpaperengine-kde/projects/`, not one of the numbered folders inside it. If your
numbered folders are already together somewhere else, select their current parent directory; you do
not need to move or copy them. Press **Refresh** after adding projects while the settings page is
open. The plugin reads projects in place and does not rewrite them.

## Shared assets and licensing

Wallpaper Engine's shared assets are proprietary content. They are not part of the GPL renderer and cannot be bundled here without redistribution permission. Scene wallpapers need these assets; Web and Video projects can often run from their project files alone.

On first launch, the plugin checks the normal user data locations and the prior `linux-wallpaperengine-kde/assets` location. It resolves symlinks to the real directory and stores or uses that path directly; it creates no Steam path link. You can choose a different directory with **Assets** in the wallpaper picker or pass it to `install.sh --assets-dir`.

If no local assets directory is available, place content you are legally permitted to use under `~/.local/share/wallpaperengine-kde/assets/` or select its existing location. The installer creates the target directory but does not download, copy, or publish Wallpaper Engine assets. A clean Linux system with no legally obtained assets can still use suitable Web and Video projects, but Scene projects will need assets supplied by the user.

Do not add Workshop downloads, the Windows application files, or an `assets/` folder to this repository.

## Why Steam is not required

The renderer and Plasma plugin are compiled from Linux source. Project discovery scans a user-selected local folder, and Scene assets are configured as an independent path. Existing Steam library layouts are recognized as an optional source of local files, but the plugin does not require Steam to be installed or running.

## Troubleshooting

- **Wallpaper type missing:** restart Plasma or log out and back in. Check that `~/.local/lib/qml` is present in `QML_IMPORT_PATH`; the installer adds a Plasma environment file for future sessions.
- **No projects listed:** choose the folder whose direct children are project directories containing `project.json`, then press **Refresh**.
- **Scene says assets are missing:** choose a directory containing `materials/` with **Assets**, or provide it with `--assets-dir`.
- **Black or failed Scene:** check that the Vulkan driver works (`vulkaninfo --summary`) and review the plugin's Plasma log. Not every Wallpaper Engine Scene feature is implemented by Linux renderers.
- **Web project fails:** make sure Qt WebEngine is installed and check whether the project depends on browser APIs unavailable in Qt WebEngine.
- **Video project fails:** install MPV or the Qt Multimedia backend and confirm the source video can be opened by that backend.

The previous Scene-only helper in one local installation used an AppImage that logged a missing Qt Wayland plugin and `.pkg` extraction failures. That helper and its launch path are not used here; this project embeds the native Scene renderer source in the build. This does not guarantee that every project package or Scene feature is supported.

## Uninstall

```sh
./install.sh --uninstall
```

Uninstall removes this plugin and its QML module. It keeps wallpaper projects, assets, saved paths, and other installed wallpaper plugins.

## Project and attribution

This repository is a standalone-path fork of [CaptSilver's KDE plugin](https://github.com/CaptSilver/wallpaper-engine-kde-plugin), which continues the work of [catsout](https://github.com/catsout/wallpaper-engine-kde-plugin) and [RainyPixel](https://github.com/RainyPixel/wallpaper-engine-kde-plugin). The native Scene renderer source is pinned as the `src/backend_scene` submodule from [CaptSilver/wallpaper-scene-renderer](https://github.com/CaptSilver/wallpaper-scene-renderer). Upstream notices and third-party license files are preserved.

See [UPSTREAM.md](UPSTREAM.md) for source revisions and license notes.
