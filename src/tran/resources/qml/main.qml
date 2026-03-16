import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Window {
    id: mainWindow
    visible: false
    width: 280
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool

    // View States Enum
    readonly property int state_HINT: 0
    readonly property int state_LOADING: 1
    readonly property int state_RESULT: 2
    readonly property int state_ERROR: 3

    property var result: null
    property int viewStatus: state_HINT

    // Simplified height management without animation
    property real targetHeight: 120
    height: targetHeight
    
    function updateHeight(newH) {
        mainWindow.targetHeight = newH
    }

    readonly property color bgColor: bridge.isDark ? "#282c34" : "#f5f6f7"
    readonly property color borderColor: bridge.isDark ? "#3e4451" : "#bbbbbb"
    readonly property color textColor: bridge.isDark ? "#e5e9f0" : "#333333"
    readonly property color pinColor: bridge.isDark ? "#dcdfe4" : "#333"
    readonly property color tagColor: "#07c3f2"
    readonly property color tagTextColor: "#282c34"
    readonly property color termBgColor: bridge.isDark ? "#3b4048" : "#f0f2f5"
    readonly property color loadingColor: bridge.isDark ? "#5c6370" : "#666"

    Connections {
        target: bridge
        function onTranslationReceived(data) {
            if (data.toast) {
                toastText.text = data.toast;
                toast.show();
                return;
            }
            if (data.requestId !== bridge.requestId) {
                return;
            }
            mainWindow.result = data;
            mainWindow.viewStatus = mainWindow.state_RESULT;
            
            if (!mainWindow.visible) {
                mainWindow.show();
            }
            mainWindow.raise();
        }
        function onResetSignal(x, y) {
            if (!mainWindow.visible) {
                mainWindow.x = x;
                mainWindow.y = y;
                mainWindow.targetHeight = 120;
            }
            mainWindow.viewStatus = mainWindow.state_LOADING;
            mainWindow.result = null;
            if (resultArea.ScrollBar && resultArea.ScrollBar.vertical)
                resultArea.ScrollBar.vertical.position = 0;
            mainWindow.show();
            mainWindow.raise();
        }
        function onShowWindowSignal(x, y) {
            if (!mainWindow.visible) {
                mainWindow.x = x;
                mainWindow.y = y;
                mainWindow.targetHeight = 120;
            }
            if (resultArea.ScrollBar && resultArea.ScrollBar.vertical)
                resultArea.ScrollBar.vertical.position = 0;
            mainWindow.show();
            mainWindow.raise();
        }
        function onHideSignal() {
            mainWindow.hide();
        }
    }

    // Debounce timer: wait for layout to stabilize before updating window height
    Timer {
        id: layoutDebounce
        interval: 16
        onTriggered: {
            var finalH = Math.min(500, Math.max(120, mainLayout.implicitHeight + 54))
            updateHeight(finalH)
        }
    }

    Rectangle {
        id: panel
        anchors.fill: parent
        radius: 8
        color: mainWindow.bgColor
        border.color: mainWindow.borderColor
        border.width: 1

        // Window Dragging (Modern DragHandler)
        DragHandler {
            acceptedButtons: Qt.LeftButton
            onActiveChanged: if (active) mainWindow.startSystemMove()
        }

        // Action Buttons Row
        Row {
            id: actionRow
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.topMargin: 8
            spacing: 12
            z: 10

            // Language Toggle Button
            Text {
                readonly property var langMap: {"zh-CN": "中", "en": "EN", "ja": "日", "ko": "韩"}
                text: langMap[bridge.defaultLang] || "文"
                color: mainWindow.pinColor
                font.pixelSize: 11
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                width: 24
                height: 20
                Rectangle {
                    anchors.fill: parent
                    color: mainWindow.pinColor
                    opacity: 0.15
                    radius: 4
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        var list = ["zh-CN", "en", "ja", "ko"];
                        var idx = list.indexOf(bridge.defaultLang);
                        bridge.defaultLang = list[(idx + 1) % list.length];
                    }
                }
            }

            // Copy All Button
            Text {
                text: "📋"
                opacity: mainWindow.result ? 1.0 : 0.4
                color: mainWindow.pinColor
                font.pixelSize: 14
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                width: 20
                height: 20
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        if (!mainWindow.result) return
                        var fullText = ""
                        if (mainWindow.result.word) {
                            for (var i = 0; i < mainWindow.result.dicts.length; i++) {
                                var d = mainWindow.result.dicts[i]
                                fullText += (d.pos ? d.pos + ": " : "") + d.terms.join(", ") + "\n"
                            }
                        } else {
                            for (var j = 0; j < mainWindow.result.trans.length; j++) {
                                fullText += mainWindow.result.trans[j].data + "\n"
                            }
                        }
                        bridge.copy(fullText.trim())
                        toastText.text = "Copied to clipboard"
                        toast.show()
                    }
                }
            }

            // Theme Toggle Button
            Text {
                text: bridge.isDark ? "🌙" : "☀️"
                color: mainWindow.pinColor
                font.pixelSize: 14
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                width: 20
                height: 20
                MouseArea {
                    anchors.fill: parent
                    onClicked: bridge.isDark = !bridge.isDark
                }
            }

            // Pin Button
            Text {
                text: bridge.isPinned ? "📌" : "📌"
                opacity: bridge.isPinned ? 1.0 : 0.6
                color: mainWindow.pinColor
                font.pixelSize: 14
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                width: 20
                height: 20
                Behavior on opacity { NumberAnimation { duration: 200 } }
                MouseArea {
                    anchors.fill: parent
                    onClicked: bridge.isPinned = !bridge.isPinned
                }
            }
        }

        ScrollView {
            id: resultArea
            anchors.fill: parent
            anchors.topMargin: 40
            anchors.bottomMargin: 12
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            clip: true
            
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AlwaysOff
            
            Column {
                id: mainLayout
                width: resultArea.availableWidth
                spacing: 8
                opacity: 1
                
                onImplicitHeightChanged: {
                    if (mainWindow.viewStatus === mainWindow.state_RESULT && mainWindow.visible) {
                        layoutDebounce.restart()
                    }
                }

                // Status Messages (Hint, Loading, Error)
                Item {
                    width: parent.width
                    height: 30
                    visible: mainWindow.viewStatus !== mainWindow.state_RESULT
                    Text {
                        anchors.centerIn: parent
                        text: {
                            if (mainWindow.viewStatus === mainWindow.state_LOADING) return "Translating...";
                            if (mainWindow.viewStatus === mainWindow.state_ERROR) return "Network Error";
                            return "Double-click Ctrl or Shift to translate";
                        }
                        color: mainWindow.loadingColor
                        font.pixelSize: 14
                    }
                }

                // Word Dictionary Mode
                Repeater {
                    model: (mainWindow.result && mainWindow.result.word) ? mainWindow.result.dicts : []
                    delegate: Column {
                        width: mainLayout.width
                        spacing: 4
                        
                        // POS Tag
                        Rectangle {
                            property string posTextStr: modelData.pos || ""
                            visible: posTextStr !== ""
                            color: mainWindow.tagColor
                            radius: 3
                            implicitWidth: posTextComp.implicitWidth + 8
                            implicitHeight: 18
                            Text {
                                id: posTextComp
                                anchors.centerIn: parent
                                text: parent.posTextStr
                                color: mainWindow.tagTextColor
                                font.pixelSize: 11
                                font.bold: true
                            }
                        }

                        // Terms Flow
                        Flow {
                            width: parent.width
                            spacing: 4
                            Repeater {
                                model: modelData.terms || []
                                delegate: Rectangle {
                                    property string termStr: modelData ? modelData.toString() : ""
                                    visible: termStr !== ""
                                    color: termMouse.containsMouse ? (bridge.isDark ? "#525d70" : "#e1e4e8") : mainWindow.termBgColor
                                    radius: 3
                                    implicitWidth: Math.min(termLabel.implicitWidth + 10, resultArea.availableWidth)
                                    implicitHeight: 22
                                    Text {
                                        id: termLabel
                                        anchors.centerIn: parent
                                        width: parent.width - 6
                                        text: parent.termStr
                                        color: mainWindow.textColor
                                        font.pixelSize: 13
                                        elide: Text.ElideRight
                                    }
                                    MouseArea {
                                        id: termMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: {
                                            if (parent.termStr) {
                                                bridge.copy(parent.termStr)
                                                toastText.text = "Copied to clipboard"
                                                toast.show()
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Sentence Translation Mode
                Repeater {
                    model: (mainWindow.result && !mainWindow.result.word) ? mainWindow.result.trans : []
                    delegate: Rectangle {
                        width: mainLayout.width
                        height: transLabel.implicitHeight + 4
                        radius: 4
                        color: transMouse.containsMouse ? (bridge.isDark ? "#3e4451" : "#e8f0fe") : "transparent"

                        Text {
                            id: transLabel
                            property string transStr: modelData.data || ""
                            anchors.centerIn: parent
                            width: parent.width - 8
                            text: transStr
                            color: mainWindow.textColor
                            font.pixelSize: 14
                            wrapMode: Text.WordWrap
                            lineHeight: 1.2
                        }
                        MouseArea {
                            id: transMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                if (transLabel.transStr) {
                                    bridge.copy(transLabel.transStr)
                                    toastText.text = "Copied to clipboard"
                                    toast.show()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Shortcut {
        sequence: "Escape"
        onActivated: mainWindow.hide()
    }

    onActiveChanged: {
        if (!mainWindow.active && !bridge.isPinned) {
            mainWindow.hide();
        }
    }

    // Toast Notification
    Rectangle {
        id: toast
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 20
        anchors.horizontalCenter: parent.horizontalCenter
        width: toastText.implicitWidth + 30
        height: 30
        color: "#cc333333"
        radius: 15
        opacity: 0
        z: 99

        Text {
            id: toastText
            anchors.centerIn: parent
            text: "Copied to clipboard"
            color: "white"
            font.pixelSize: 12
        }

        states: State {
            name: "visible"
            PropertyChanges { target: toast; opacity: 0.9 }
        }

        transitions: Transition {
            NumberAnimation { properties: "opacity"; duration: 200 }
        }

        function show() {
            toast.state = "visible"
            hideTimer.restart()
        }

        Timer {
            id: hideTimer
            interval: 800
            onTriggered: toast.state = ""
        }
    }

    onVisibleChanged: {
        if (visible && !bridge.isPinned) {
            var sX = Screen.virtualX
            var sY = Screen.virtualY
            var sW = Screen.availableWidth
            var sH = Screen.availableHeight
            
            if (mainWindow.x + mainWindow.width > sX + sW) 
                mainWindow.x = sX + sW - mainWindow.width - 10;
            if (mainWindow.y + mainWindow.height > sY + sH) 
                mainWindow.y = sY + sH - mainWindow.height - 10;
            if (mainWindow.x < sX) mainWindow.x = sX + 10;
            if (mainWindow.y < sY) mainWindow.y = sY + 10;
        }
    }
}
