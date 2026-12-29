// Test stub — see tests/qml/_stubs/README.md for contract.
// Real source: src/PluginInfo.hpp + src/PluginInfo.cpp
// Last contract review: 2026-05-27

import QtQuick
import Qt.labs.platform 1.1
QtObject {
    property string version: "test-stub"
    property string cache_path: ""
    property string default_assets_path:
        StandardPaths.writableLocation(StandardPaths.GenericDataLocation) + "/wallpaperengine-kde/assets"
    property string default_project_path:
        StandardPaths.writableLocation(StandardPaths.GenericDataLocation) + "/wallpaperengine-kde/projects"
}
