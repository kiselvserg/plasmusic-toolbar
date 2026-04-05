import QtQuick 2.15
import QtQml.Models 2.3
import org.kde.plasma.private.mpris as Mpris

Item {
    id: root
    visible: false

    property var mpris2Model: Mpris.Mpris2Model {
        onRowsInserted: Qt.callLater(root.selectBestPlayer)
        onRowsRemoved: Qt.callLater(root.selectBestPlayer)
    }

    property var sourceIdentities: []
    property bool isManualMode: false
    onSourceIdentitiesChanged: {
        isManualMode = sourceIdentities && sourceIdentities.length > 0;
        Qt.callLater(root.selectBestPlayer);
    }

    Timer {
        id: playerCheckTimer
        interval: 2000
        running: root.isManualMode
        repeat: true
        onTriggered: root.selectBestPlayer()
    }

    function selectBestPlayer() {
        const model = mpris2Model;
        const CONTAINER_ROLE = Qt.UserRole + 1;
        const pool = root.sourceIdentities;
        const rowCount = model.rowCount();

        if (rowCount === 0) {
            return;
        }

        if (!root.isManualMode) {
            return;
        }

        let bestIndex = -1;
        let bestPriority = 0;

        for (let i = 1; i < rowCount; i++) {
            const player = model.data(model.index(i, 0), CONTAINER_ROLE);
            if (!player || !pool.includes(player.identity)) {
                continue;
            }
            const priority = player.playbackStatus === Mpris.PlaybackStatus.Playing ? 2 :
                             player.playbackStatus === Mpris.PlaybackStatus.Paused ? 1 : 0;
            if (priority > bestPriority) {
                bestIndex = i;
                bestPriority = priority;
                if (priority === 2) {
                    break;
                }
            }
        }

        if (bestIndex > 0) {
            if (model.currentIndex !== bestIndex) {
                model.currentIndex = bestIndex;
            }
        }
    }

    readonly property bool ready: {
        const player = mpris2Model.currentPlayer;
        if (!player) {
            return false;
        }
        if (!root.isManualMode) {
            return true;
        }
        return sourceIdentities.includes(player.identity);
    }

    readonly property string artists: ready ? mpris2Model.currentPlayer.artist : ""
    readonly property string title: ready ? mpris2Model.currentPlayer.track : ""
    readonly property string album: ready ? mpris2Model.currentPlayer.album : ""
    readonly property int playbackStatus: ready ? mpris2Model.currentPlayer.playbackStatus : Mpris.PlaybackStatus.Unknown
    readonly property int shuffle: ready ? mpris2Model.currentPlayer.shuffle : Mpris.ShuffleStatus.Unknown
    readonly property string artUrl: ready ? mpris2Model.currentPlayer.artUrl : ""
    readonly property int loopStatus: ready ? mpris2Model.currentPlayer.loopStatus : Mpris.LoopStatus.Unknown
    readonly property double songPosition: ready ? mpris2Model.currentPlayer.position : 0
    readonly property double songLength: ready ? mpris2Model.currentPlayer.length : 0
    readonly property real volume: ready ? mpris2Model.currentPlayer.volume : 0
    readonly property string identity: ready ? mpris2Model.currentPlayer.identity : ""

    readonly property bool canGoNext: ready ? mpris2Model.currentPlayer.canGoNext : false
    readonly property bool canGoPrevious: ready ? mpris2Model.currentPlayer.canGoPrevious : false
    readonly property bool canPlay: ready ? mpris2Model.currentPlayer.canPlay : false
    readonly property bool canPause: ready ? mpris2Model.currentPlayer.canPause : false
    readonly property bool canSeek: ready ? mpris2Model.currentPlayer.canSeek : false
    readonly property bool canRaise: ready ? mpris2Model.currentPlayer.canRaise : false

    readonly property bool canChangeShuffle: ready ? mpris2Model.currentPlayer.shuffle != undefined : false
    readonly property bool canChangeLoopStatus: ready ? mpris2Model.currentPlayer.loopStatus != undefined : false

    function playPause() {
        mpris2Model.currentPlayer?.PlayPause();
    }

    function setPosition(position) {
        mpris2Model.currentPlayer.position = position;
    }

    function next() {
        mpris2Model.currentPlayer?.Next();
    }

    function previous() {
        mpris2Model.currentPlayer?.Previous();
    }

    function updatePosition() {
        mpris2Model.currentPlayer?.updatePosition();
    }

    function setVolume(volume) {
        mpris2Model.currentPlayer.volume = volume;
    }

    function changeVolume(delta, showOSD) {
        mpris2Model.currentPlayer.changeVolume(delta, showOSD);
    }

    function setShuffle(shuffle) {
        mpris2Model.currentPlayer.shuffle = shuffle;
    }

    function setLoopStatus(loopStatus) {
        mpris2Model.currentPlayer.loopStatus = loopStatus;
    }

    function raise() {
        mpris2Model.currentPlayer.Raise();
    }
}
