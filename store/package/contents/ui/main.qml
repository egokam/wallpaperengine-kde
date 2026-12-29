import QtQuick
import org.kde.plasma.plasmoid

WallpaperItem {
    Rectangle {
        anchors.fill: parent
        color: "#20242a"

        Column {
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 720)
            spacing: 14

            Text {
                width: parent.width
                text: "Finish setting up WallpaperEngine KDE"
                color: "white"
                font.pixelSize: 28
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
            }

            Text {
                width: parent.width
                text: "Open this wallpaper’s settings for the setup command. The native renderer must be built for your system before this wallpaper can run."
                color: "#d7dce2"
                font.pixelSize: 16
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
            }
        }
    }
}
