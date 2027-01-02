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

The legacy renderer source is a pinned GPL-2.0 submodule. `make-srpm.sh` includes the recursive
source in the source RPM. The RPM contains the Plasma plugin, not the separate 280+ MB
`linux-wallpaperengine-kde` runtime; install that engine through WE Manager or run
`bash tools/scripts/install-linux-wallpaperengine.sh` from a checkout to download the pinned
portable build. Wallpaper Engine assets and community projects are not packaged and must be
supplied from local files.
