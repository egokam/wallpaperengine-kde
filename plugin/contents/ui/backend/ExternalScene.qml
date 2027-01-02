import QtQuick 2.5
import com.github.egokam.wallpaperEngineKde 1.2
import ".."

Item {
    id: sceneItem
    anchors.fill: parent
    property bool frameShown: false
    property string source: ""
    property string assets: ""
    property int displayMode: background.displayMode
    property string userPropsJson: background.userPropsJson
    property bool _paused: false

    readonly property string scaling:
        displayMode === Common.DisplayMode.Aspect ? "fit"
      : displayMode === Common.DisplayMode.Crop ? "fill" : "stretch"

    property var volumeFade: Common.createVolumeFade(
        sceneItem,
        Qt.binding(function() { return background.mute ? 0 : background.volume; }),
        (volume) => { engine.volume = volume / 100.0; }
    )

    ExternalSceneEngine {
        id: engine
        anchors.fill: parent
        source: sceneItem.source
        assets: sceneItem.assets
        fps: background.fps
        speed: background.speed
        volume: background.mute ? 0 : background.volume / 100.0
        muted: background.mute
        scaling: sceneItem.scaling
        userProperties: sceneItem.userPropsJson
        msaaMode: background.msaaMode
        renderScale: background.renderScale
        hdrOutput: background.hdrOutput
        postProcessing: background.postProcessing
        mouseInput: background.mouseInput

        onFrameReady: {
            sceneItem.frameShown = true;
            background.sig_backendFirstFrame("scene");
        }
        onLoadFailed: sceneItem.showLoadFailure(reason)
    }

    Component.onCompleted: {
        background.externalSceneSurfaceCount++;
        background.nowBackend = "scene";
    }
    Component.onDestruction: background.externalSceneSurfaceCount =
                                 Math.max(0, background.externalSceneSurfaceCount - 1)

    function showLoadFailure(reason) {
        if (sceneItem.parent && typeof sceneItem.parent.loadInfoShow === "function")
            sceneItem.parent.loadInfoShow(reason);
        else
            console.warn("[WEK] external Scene engine failed: " + reason);
    }

    function play() {
        _paused = false;
        volumeFade.start();
        engine.play();
    }

    function pause() {
        _paused = true;
        volumeFade.stop();
        engine.pause();
    }

    function freezeOptions() {
        displayMode = displayMode;
        userPropsJson = userPropsJson;
        engine.fps = engine.fps;
        engine.speed = engine.speed;
        engine.volume = engine.volume;
        engine.muted = engine.muted;
        engine.scaling = engine.scaling;
        engine.userProperties = engine.userProperties;
        engine.msaaMode = engine.msaaMode;
        engine.renderScale = engine.renderScale;
        engine.hdrOutput = engine.hdrOutput;
        engine.postProcessing = engine.postProcessing;
        engine.mouseInput = engine.mouseInput;
        volumeFade.freeze();
    }

    function getMouseTarget() {
        return null;
    }
}
