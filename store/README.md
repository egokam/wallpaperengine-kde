# KDE Store package

This directory contains the bootstrap package and archive builder for Plasma's **Get New
Wallpaper Plugins** dialog.

The Store can install the Plasma wallpaper package, but this project also needs a native Qt QML
module compiled for the user's system. The bootstrap package therefore displays setup instructions
and includes `contents/scripts/setup.sh`. Users run that script in a terminal; it clones the public
source with recursive submodules, installs build dependencies, builds the plugin, and installs the
pinned open-source `linux-wallpaperengine-kde` Scene runtime. The Store archive contains no runtime,
Steam assets, or wallpapers itself.

Build the KPackage archive with:

```sh
tools/scripts/make-kde-store-package.sh
```

The resulting archive is written under `build/store/`. It can be attached to a KDE Store item in the
**Plasma Wallpaper Plugin6** category. Store listing screenshots and the final store item still need
to be added through a KDE Store account; this repository does not contain user wallpaper imagery.

Users who ran the setup script can remove the native module and package with:

```sh
bash ~/.local/share/plasma/wallpapers/com.github.egokam.wallpaperEngineKde/contents/scripts/uninstall.sh
```

This removes only this plugin, its QML module, and the environment file created by the installer.
It keeps the shared engine runtime, wallpaper projects, shared assets, and saved path settings.
