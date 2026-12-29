# RPM packaging

The repository includes an RPM spec for Fedora-family distributions. No COPR repository is
configured for this fork. For a user-local installation on Plasma 6, the recommended path is the
source installer in the top-level [README](../README.md).

To build an RPM from a recursive checkout:

```sh
git clone --recurse-submodules https://github.com/egokam/wallpaperengine-kde.git
cd wallpaperengine-kde
sudo dnf builddep ./rpm/wek.spec
tools/scripts/make-srpm.sh --outdir /tmp/wek-srpm
rpmbuild --define='_topdir /tmp/wek-rpmbuild' --rebuild /tmp/wek-srpm/*.src.rpm
```

The renderer source is a pinned GPL-2.0 submodule. `make-srpm.sh` includes the recursive source in
the source RPM. The package includes no Wallpaper Engine assets or community projects; users must
supply their own local files and choose their asset and project paths in the wallpaper settings.
