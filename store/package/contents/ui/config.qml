import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    spacing: 12

    Label {
        Layout.fillWidth: true
        text: "Build the native renderer for this computer to finish installation. This takes a few minutes and may ask for your system password to install build dependencies."
        wrapMode: Text.WordWrap
    }

    Label {
        Layout.fillWidth: true
        text: "1. Make sure Git is installed and you have an internet connection.\n2. Run this command in a terminal:"
        wrapMode: Text.WordWrap
    }

    TextField {
        Layout.fillWidth: true
        text: "bash ~/.local/share/plasma/wallpapers/com.github.egokam.wallpaperEngineKde/contents/scripts/setup.sh"
        readOnly: true
        selectByMouse: true
    }

    Label {
        Layout.fillWidth: true
        text: "The setup script builds and installs the plugin from its GPL-licensed source. It does not download wallpaper projects or proprietary Wallpaper Engine assets. Restart Plasma after it finishes."
        wrapMode: Text.WordWrap
    }

    Label {
        Layout.fillWidth: true
        text: "Scene wallpapers need a local assets folder. You can choose it in the plugin settings after setup. Web and Video wallpapers can often run from their project files alone."
        wrapMode: Text.WordWrap
    }
}
