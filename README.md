# WallpaperEngine KDE

WallpaperEngine KDE is a **KDE Plasma 6 wallpaper plugin** for Wallpaper Engine projects already available on your Linux system. It is not a wallpaper browser or a standalone desktop application. The plugin owns the wallpaper picker, configuration, and lifecycle. For Scene projects it launches and controls the open-source `linux-wallpaperengine-kde` renderer; Web and Video projects use the plugin's Qt WebEngine and MPV backends.

## What it supports

| Project type | Renderer | Needed for playback |
| --- | --- | --- |
| Scene | `linux-wallpaperengine-kde`, controlled by this Plasma plugin | A supported project, Wallpaper Engine shared assets, and a working OpenGL 3.3+ driver |
| Web | Qt WebEngine | A local project with `index.html`; some browser features can vary |
| Video | MPV, with Qt Multimedia fallback | A local video project or video file |

Wallpapers that require launching a Windows executable are not supported. Compatibility also depends on the features used by each project.

## Install

```sh
git clone https://github.com/egokam/wallpaperengine-kde.git
cd wallpaperengine-kde
./install.sh
```

This is the normal install flow. The installer initializes the Scene source submodule, installs build dependencies through `pacman`, `apt-get`, or `dnf`, downloads and verifies the pinned Scene runtime, builds the Plasma plugin against the local Qt/KDE libraries, and installs the plugin into your user account. It copies a local root `assets/` folder when present, uses existing Steam or WE Manager assets when found, or downloads the ZIP configured in `ASSETS_URL`.

On Arch Linux, the installer runs `pacman -Syu --needed` because Arch does not support partial upgrades. Pacman will show the full system update and dependency transaction for review before applying it. Other supported package managers install the required dependencies without requesting a full distribution upgrade.

When it finishes, the installer prints the exact folder for your wallpaper projects. On a standard Steam library, place each numbered wallpaper folder under `~/.local/share/Steam/steamapps/workshop/content/431960/`; each one needs a `project.json`. Scene projects also require shared Wallpaper Engine assets. The installer finds a local copy or tries the configured ZIP, but Steam assets are not shipped in this public repository.

The installer may ask for administrator access to install system build dependencies. Use `--no-deps` only if those dependencies are already installed:

```sh
./install.sh --no-deps
```

You can set custom project and asset paths during installation:

```sh
./install.sh --projects-dir /path/to/project-library --assets-dir /path/to/assets
```

`--assets-dir` must point to a shared assets directory containing `materials/`. `--projects-dir` must point to a parent folder whose direct children are wallpaper project folders.

Plasma 6 must already be installed because this is a Plasma plugin. The installer builds with Qt 6.7 or newer. The portable Scene runtime supports x86_64 with glibc 2.35 or newer and needs a working graphics/display stack. A graphics driver with OpenGL 3.3 or newer is required for Scene projects.

After installation, open the desktop's **Configure Desktop and Wallpaper** settings (or **System Settings → Wallpaper**) and choose **Wallpaper Type → WallpaperEngine KDE**. If the wallpaper type is not listed yet, restart Plasma or log out and back in so Plasma loads the new QML module.

## Where to put wallpaper folders

Put the numbered wallpaper folders directly inside the standard Steam Workshop directory:

```text
~/.local/share/Steam/steamapps/workshop/content/431960/
```

Each numbered folder is one wallpaper project and must contain `project.json`. Select the parent `431960/` folder in the plugin's **Library** setting, not an individual wallpaper folder. A typical layout looks like this:

```text
~/.local/share/Steam/steamapps/workshop/content/431960/
├── 1606988281/
│   ├── project.json
│   ├── preview.jpg
│   └── scene.pkg
└── 1628422339/
    ├── project.json
    ├── preview.jpg
    └── index.html
```

Projects can stay where they are; the plugin does not need them copied into its own folder. To use another location, open the plugin's wallpaper settings, choose **Library**, select the parent folder, and press **Refresh**. You can also pass the folder with `--projects-dir` during installation.

If Steam uses a different library, select that folder in **Library**. When no custom path is saved, the plugin also checks `~/.steam/steam/steamapps/workshop/content/431960/`, `~/Documents/wallpapers/wallpaper-engine-*/projects/`, and `~/.local/share/wallpaperengine-kde/projects/`. The installer prints the recommended Workshop path if it finds no projects.

## Shared assets

Shared assets are separate from the numbered Workshop project folders. Scene projects may refer to common materials, shaders, fonts, and effects that live in Wallpaper Engine's shared `assets/` directory. A project-local `assets/` folder does not necessarily replace those shared files.

The installer handles assets in this order:

1. If this checkout or extracted local bundle contains `assets/materials/`, it copies that folder tree to `~/.local/share/wallpaperengine-kde/assets/` without overwriting files already there, then saves this path for the plugin.
2. Otherwise it checks WE Manager's `~/.local/share/linux-wallpaperengine-kde/assets/` and the usual Steam install locations. It saves the first directory that contains `materials/`.
3. If it finds no valid local assets, it reads the download address from [`ASSETS_URL`](ASSETS_URL), downloads the ZIP, checks its paths, and extracts either a top-level `materials/` tree or an `assets/materials/` tree into `~/.local/share/wallpaperengine-kde/assets/`. The configured address is `https://allowed.content.com/assets.zip`. If it cannot download or validate that archive, it prints a warning and continues the plugin installation.

You can instead point the plugin at an existing directory with **Assets** in the wallpaper settings or install with `--assets-dir /path/to/assets`. The plugin passes the saved path to the Scene renderer.

For a local install, you can place your own assets under the repository's root `assets/` directory. That directory is ignored by Git, and the installer copies it when `materials/` is present. Do not force-add Steam assets, Workshop downloads, or Windows Wallpaper Engine application files to the public repository. Steam's [Subscriber Agreement](https://store.steampowered.com/subscriber_agreement/?l=english) limits copying and redistribution of Steam content; use assets available through your own licensed installation.

Web and Video projects can often play without shared Scene assets. The renderer's upstream [asset notes](https://github.com/WallpaperEngineLover/linux-wallpaperengine-kde#assets) describe its own lookup behavior.

## Configure and play a wallpaper

1. Install the plugin and restart Plasma if it does not appear in the wallpaper type list.
2. Open **System Settings → Wallpaper**, choose **WallpaperEngine KDE**, and select the library containing your projects. For Steam Workshop projects, that is normally `~/.local/share/Steam/steamapps/workshop/content/431960/`.
3. Press **Refresh** if you added a project while the settings page was open.
4. Select a project folder that contains `project.json`. The plugin chooses the Scene, Web, or Video backend from the project type.
5. For Scene projects, make sure the Assets setting points to a directory containing `materials/`.

The plugin runs the Scene renderer only while a Scene wallpaper is active and stops it when the wallpaper is removed. The pinned renderer version is recorded in `ENGINE_VERSION`; its download digest is in `ENGINE_SHA256`.

## Update

From the checkout, update the source and submodule, then run the same installer:

```sh
git pull
git submodule update --init --recursive
./install.sh
```

The plugin rebuilds against the current system libraries and installs the pinned renderer version selected by the source. Your selected library path, projects, and assets stay in your home directory. Older plugin-owned renderer versions are kept.

## Files installed and kept

- Plasma wallpaper package: `~/.local/share/plasma/wallpapers/com.github.egokam.wallpaperEngineKde/`
- Native QML module: `~/.local/lib/qml/com/github/egokam/wallpaperEngineKde/`
- Pinned Scene runtime: `~/.local/share/wallpaperengine-kde/engine-v<version>/`
- Plugin data and fallback libraries: `~/.local/share/wallpaperengine-kde/`
- Saved library and assets paths: `~/.config/wallpaperengine-kde/`
- Plasma QML import path setup: `~/.config/plasma-workspace/env/wallpaperengine-kde.sh`

The plugin does not install or start Steam. Existing Steam project and asset folders are read in place.

## Troubleshooting

- **WallpaperEngine KDE is missing from the wallpaper type list:** restart Plasma or log out and back in. Check that `~/.local/lib/qml` is in `QML_IMPORT_PATH`; the installer adds the Plasma environment file for new sessions.
- **No projects are listed:** set the library to the parent directory containing numbered folders with `project.json`, then press **Refresh**. For Steam Workshop, select `431960/`.
- **A Scene wallpaper says assets are missing:** check that the chosen asset directory contains `materials/`. A valid local `assets/materials/` folder is copied on install; an empty directory created by the installer is not the shared asset set.
- **The Scene engine is missing or will not start:** rerun `./install.sh`. The included portable runtime needs x86_64 and glibc 2.35 or newer. Check the Plasma log for engine output.
- **Scene is black or incomplete:** check OpenGL 3.3 support, the project files, and the assets path. Some Wallpaper Engine features may not be implemented by the Linux renderer.
- **Web project fails:** confirm Qt WebEngine is installed. Some projects depend on browser APIs or web services unavailable to Qt WebEngine.
- **Video project fails:** confirm MPV or the Qt Multimedia backend is installed and that the video file is readable.

## Uninstall

From the source checkout or extracted bundle, run:

```sh
./install.sh --uninstall
```

This removes the user-installed Plasma package, QML module, and the environment file managed by this installer. It keeps the pinned engine, project folders, assets, and saved paths. It does not remove a system package installed separately by a distribution package manager.

## Licenses and upstream projects

The plugin is GPL-2.0. The Scene source submodule and third-party notices are documented in [UPSTREAM.md](UPSTREAM.md) and the [third-party license index template](THIRD_PARTY_LICENSES.md.in). The external `linux-wallpaperengine-kde` runtime has its own upstream license, included in the install bundle with its pinned source release information. Wallpaper Engine shared assets and community wallpapers are separate content and are not covered by the plugin's license.
