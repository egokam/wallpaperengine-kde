# WallpaperEngine KDE

WallpaperEngine KDE is a **KDE Plasma 6 wallpaper plugin** for Wallpaper Engine projects already available on your Linux system. It is not a wallpaper browser or a standalone desktop application. The plugin owns the wallpaper picker, configuration, and lifecycle. For Scene projects it launches and controls the open-source `linux-wallpaperengine-kde` renderer; Web and Video projects use the plugin's Qt WebEngine and MPV backends.

## What it supports

| Project type | Renderer | Needed for playback |
| --- | --- | --- |
| Scene | `linux-wallpaperengine-kde`, controlled by this Plasma plugin | A supported project, Wallpaper Engine shared assets, and a working OpenGL 3.3+ driver |
| Web | Qt WebEngine | A local project with `index.html`; some browser features can vary |
| Video | MPV, with Qt Multimedia fallback | A local video project or video file |

Wallpapers that require launching a Windows executable are not supported. Compatibility also depends on the features used by each project.

## Requirements

- KDE Plasma 6. Plasma itself must already be installed because this project is a Plasma plugin.
- Qt 6.7 or newer and the matching KDE/Plasma development files. The installer builds the plugin on the target computer so its Qt/QML module matches that computer's Plasma libraries.
- A supported Linux package manager for automatic build-dependency installation: `pacman`, `apt-get`, or `dnf`. The installer asks for administrator access with `sudo` or `pkexec` when needed. Package downloads need network access unless the packages are already cached.
- The included portable Scene renderer supports x86_64 with glibc 2.35 or newer. It carries most of its own libraries but still needs the system graphics, display, and audio stack.
- A graphics driver with OpenGL 3.3 or newer for Scene projects.

You do not need Git, WE Manager, or Steam running when installing from the release bundle. Scene wallpapers still need shared assets from a Wallpaper Engine installation. See [Shared assets](#shared-assets).

## Install

### One-download release bundle

Download `wallpaperengine-kde-*-linux-x86_64.tar.gz` from [GitHub Releases](https://github.com/egokam/wallpaperengine-kde/releases), extract it, then run the installer from the extracted folder:

```sh
tar -xzf wallpaperengine-kde-*-linux-x86_64.tar.gz
cd wallpaperengine-kde-*
./install.sh
```

The bundle contains the plugin source, its recursive Scene source submodule, and the pinned portable `linux-wallpaperengine-kde` runtime. The installer checks the runtime archive's SHA-256 before installing it. It then installs build dependencies through the system package manager, builds against the local Plasma/Qt stack, and installs the plugin and QML module into your user directories.

The CI release bundle does not contain anyone's private Steam assets. A bundle built locally with `tools/scripts/make-install-bundle.sh` includes the local root `assets/` folder when it contains `materials/`; the installer then copies those files into the plugin's user data directory.

### Install from source

```sh
git clone --recurse-submodules https://github.com/egokam/wallpaperengine-kde.git
cd wallpaperengine-kde
./install.sh
```

The source installer downloads the pinned Scene runtime if a usable plugin-owned copy is not installed. Use `--no-deps` only when the build dependencies are already installed:

```sh
./install.sh --no-deps
```

You can set custom project and asset paths during installation:

```sh
./install.sh --projects-dir /path/to/project-library --assets-dir /path/to/assets
```

`--assets-dir` must point to a shared assets directory containing `materials/`. `--projects-dir` must point to a parent folder whose direct children are wallpaper project folders.

After installation, open the desktop's **Configure Desktop and Wallpaper** settings (or **System Settings → Wallpaper**) and choose **Wallpaper Type → WallpaperEngine KDE**. If the wallpaper type is not listed yet, restart Plasma or log out and back in so Plasma loads the new QML module.

## Where to put wallpaper projects

The **Library** path selected in wallpaper settings takes precedence. If it is unset, the plugin searches these default locations in order:

1. The standard Linux Steam Workshop folder:

   ```text
   ~/.local/share/Steam/steamapps/workshop/content/431960/
   ```

2. `~/.steam/steam/steamapps/workshop/content/431960/`.
3. Project folders under `~/Documents/wallpapers/wallpaper-engine-*/projects/` (including `myprojects` and `workshop`).
4. The plugin's standalone folder: `~/.local/share/wallpaperengine-kde/projects/`.

The selected library must be the **parent folder** containing the numbered project folders. For your usual Steam Workshop path, select `431960/`, not one of the numbered folders. A typical library looks like this:

```text
431960/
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

## Shared assets

Shared assets are separate from the numbered Workshop project folders. Scene projects may refer to common materials, shaders, fonts, and effects that live in Wallpaper Engine's shared `assets/` directory. A project-local `assets/` folder does not necessarily replace those shared files.

The installer handles assets in this order:

1. If this checkout or extracted local bundle contains `assets/materials/`, it copies that folder tree to `~/.local/share/wallpaperengine-kde/assets/` without overwriting files already there, then saves this path for the plugin.
2. Otherwise it checks WE Manager's `~/.local/share/linux-wallpaperengine-kde/assets/` and the usual Steam install locations. It saves the first directory that contains `materials/`.
3. If it finds no valid assets, it creates the plugin's empty assets directory and prints a warning. Scene playback will need assets added later.

You can instead point the plugin at an existing directory with **Assets** in the wallpaper settings or install with `--assets-dir /path/to/assets`. The plugin passes the saved path to the Scene renderer. It does not download Steam assets or create Steam symlinks.

For a local install, you can place your own assets under the repository's root `assets/` directory. That directory is ignored by Git; a locally built bundle includes it, but CI-built public release bundles omit it. Do not force-add private Steam assets, Workshop downloads, or Windows Wallpaper Engine application files to the public repository. The open-source Linux renderer and its license are included separately from these assets.

Web and Video projects can often play without shared Scene assets. The renderer's upstream [asset notes](https://github.com/WallpaperEngineLover/linux-wallpaperengine-kde#assets) describe its own lookup behavior.

## Configure and play a wallpaper

1. Install the plugin and restart Plasma if it does not appear in the wallpaper type list.
2. Open **System Settings → Wallpaper**, choose **WallpaperEngine KDE**, and select the library containing your projects. For Steam Workshop projects, that is normally `~/.local/share/Steam/steamapps/workshop/content/431960/`.
3. Press **Refresh** if you added a project while the settings page was open.
4. Select a project folder that contains `project.json`. The plugin chooses the Scene, Web, or Video backend from the project type.
5. For Scene projects, make sure the Assets setting points to a directory containing `materials/`.

The plugin runs the Scene renderer only while a Scene wallpaper is active and stops it when the wallpaper is removed. The pinned renderer version is recorded in `ENGINE_VERSION`; its download digest is in `ENGINE_SHA256`.

## Update

Download and extract the newer release bundle, then run its `./install.sh`. It rebuilds the plugin against the current system libraries and installs the pinned renderer version that ships with that release. Your selected library path, projects, and assets stay in your home directory. Older plugin-owned renderer versions are kept so an existing installation is not silently deleted.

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
