import QtQuick
import Quickshell
import Quickshell.Io
import ".."
import "../data"
import "../lib/Calculator.js" as Calculator
import "../lib/Fuzzy.js" as Fuzzy

Item {
    id: root

    property int itemRadius: 12
    property int contentMargin: 10

    readonly property int itemHeight: 50
    readonly property int itemSpacing: 2

    signal closeRequested()
    signal launched()

    readonly property int resultCount: list.count
    readonly property string query: search.text
    property var results: []

    // ---- Built-in ("> ...") mode -------------------------------------------

    // "" = normal launcher, "menu" = after typing ">", "calc" / "emoji" = a tool.
    // The prefix is not kept in the text field; an icon is shown instead.
    property string mode: ""
    readonly property bool builtinMode: mode !== ""

    // The calculator shows its result in the search bar, so it has no list.
    readonly property bool showList: mode !== "calc"
    property string calcValue: ""

    function copyCalc() {
        if (calcValue === "")
            return

        copyText(calcValue)
        root.launched()
    }

    readonly property var modeGlyphs: ({
        "menu": "\uf105",
        "calc": "\uf1ec",
        "emoji": "\uf118"
    })

    // Shutdown / reboot need a second Enter to confirm.
    property string pendingAction: ""

    readonly property var builtinCommands: [
        {
            kind: "calc",
            names: ["calc", "calculator"],
            glyph: "\uf1ec",
            name: "Calculator",
            genericName: "Evaluate an expression",
            enter: "calc"
        },
        {
            kind: "emoji",
            names: ["emoji", "emojis"],
            glyph: "\uf118",
            name: "Emoji picker",
            genericName: "Search and copy an emoji",
            enter: "emoji"
        },
        {
            kind: "shutdown",
            names: ["shutdown", "poweroff"],
            glyph: "\uf011",
            name: "Shutdown",
            genericName: "Power off the computer"
        },
        {
            kind: "reboot",
            names: ["reboot", "restart"],
            glyph: "\uf021",
            name: "Reboot",
            genericName: "Restart the computer"
        }
    ]

    // ---- Frecency (idea from fff): apps you launch often / recently rank higher ----

    property var frecency: ({})
    readonly property real halfLifeMs: 14 * 24 * 3600 * 1000

    function frecencyValue(id) {
        const entry = frecency[id]
        if (!entry)
            return 0

        return entry.v * Math.pow(0.5, (Date.now() - entry.t) / halfLifeMs)
    }

    // 0..100, grows slowly with use and fades with a two-week half-life.
    function frecencyBonus(id) {
        const v = frecencyValue(id)
        return v <= 0 ? 0 : Math.min(100, Math.round(Math.log(1 + v) / Math.LN2 * 30))
    }

    function recordLaunch(id) {
        if (!id)
            return

        const next = Object.assign({}, frecency)
        next[id] = { v: frecencyValue(id) + 1, t: Date.now() }
        frecency = next

        if (typeof frecencyFile.setText === "function")
            frecencyFile.setText(JSON.stringify(next))
    }

    FileView {
        id: frecencyFile

        path: Quickshell.statePath("launcher-frecency.json")

        onLoaded: {
            try {
                root.frecency = JSON.parse(text())
            } catch (e) {
                root.frecency = ({})
            }
            root.refresh()
        }
    }

    Component.onCompleted: {
        const dir = Quickshell.statePath("launcher-frecency.json").replace(/\/[^\/]*$/, "")
        Quickshell.execDetached(["mkdir", "-p", dir])
    }

    function menuEntry(command) {
        return {
            kind: command.kind,
            glyph: command.glyph,
            name: command.name,
            genericName: command.genericName,
            enter: command.enter
        }
    }

    function calcResultEntry(expr, text) {
        return {
            kind: "calc",
            glyph: "=",
            name: text,
            genericName: "Press Enter to copy  ·  " + expr,
            value: text
        }
    }

    function emojiResults(query) {
        const tokens = query.toLowerCase().split(/\s+/).filter(t => t.length > 0)
        const data = EmojiData.list
        const scored = []

        for (let i = 0; i < data.length; i++) {
            const item = data[i]
            let score = 1

            if (tokens.length > 0) {
                const name = item[1].toLowerCase()
                const haystack = name + " " + item[2].toLowerCase()

                if (tokens.every(t => haystack.includes(t))) {
                    score = name.startsWith(tokens[0]) ? 3 : (name.includes(tokens[0]) ? 2 : 1)
                } else if (tokens.length === 1 && tokens[0].length >= 3 && Fuzzy.fuzzyScore(tokens[0], name) > 0) {
                    score = 0.5
                } else {
                    continue
                }
            }

            scored.push({ score: score, index: i })
        }

        scored.sort((a, b) => b.score - a.score || a.index - b.index)

        return scored.map(s => {
            const item = data[s.index]
            return { kind: "emoji", glyph: item[0], name: item[1], genericName: "", value: item[0] }
        })
    }

    function builtinResults(currentMode, raw) {
        if (currentMode === "emoji")
            return emojiResults(raw)

        // "menu": list tools, filtered by what was typed
        const lower = raw.replace(/^\s+/, "").toLowerCase()
        const first = lower.split(/\s+/)[0]

        if (!first)
            return builtinCommands.map(menuEntry)

        // ">2+2" works without choosing the calculator first
        if (/[0-9]/.test(lower)) {
            const result = Calculator.evaluate(lower)
            if (result !== null)
                return [calcResultEntry(lower, result)]
        }

        return builtinCommands
            .filter(c => c.names.some(n => n.startsWith(first)))
            .map(menuEntry)
    }

    // Moves a leading ">" and "calc " / "emoji " out of the text field into `mode`.
    function normalizeInput() {
        let text = search.text

        if (mode === "") {
            const trimmed = text.replace(/^\s+/, "")
            if (trimmed.charAt(0) !== ">")
                return

            mode = "menu"
            text = trimmed.slice(1)
        }

        if (mode === "menu") {
            const m = text.match(/^\s*(calc|calculator|emoji|emojis)\s([\s\S]*)$/i)
            if (m) {
                mode = m[1].toLowerCase().indexOf("calc") === 0 ? "calc" : "emoji"
                text = m[2]
            }
        }

        if (text !== search.text) {
            search.text = text
            search.cursorPosition = search.text.length
        }
    }

    function leaveMode() {
        mode = mode === "menu" ? "" : "menu"
        pendingAction = ""
        refresh()
    }

    function enterMode(newMode) {
        mode = newMode
        pendingAction = ""
        search.text = ""
        refresh()
    }

    function copyText(text) {
        Quickshell.execDetached(["wl-copy", "--", text])
    }

    function executeBuiltin(entry) {
        // Menu entries (Calculator / Emoji picker) switch into that tool.
        if (entry.enter) {
            enterMode(entry.enter)
            return
        }

        switch (entry.kind) {
        case "calc":
        case "emoji":
            copyText(entry.value)
            root.launched()
            break
        case "shutdown":
        case "reboot":
            if (root.pendingAction !== entry.kind) {
                root.pendingAction = entry.kind
                return
            }
            Quickshell.execDetached(["systemctl", entry.kind === "shutdown" ? "poweroff" : "reboot"])
            root.pendingAction = ""
            root.launched()
            break
        }
    }

    // ---- Launcher ----------------------------------------------------------

    function focusInput() {
        refresh()
        search.forceActiveFocus()
    }

    function reset() {
        pendingAction = ""
        mode = ""
        search.text = ""
    }

    function refresh() {
        if (mode === "calc") {
            const expr = search.text.trim()
            const value = expr ? Calculator.evaluate(expr) : null
            calcValue = value === null ? "" : value
            results = []
            list.currentIndex = -1
            return
        }

        if (mode !== "") {
            results = builtinResults(mode, search.text)
            list.currentIndex = results.length > 0 ? 0 : -1
            return
        }

        // "!term" (3+ characters) excludes apps containing that term, like in fff.
        const isExclusion = p => p.charAt(0) === "!" && p.length >= 4
        const parts = search.text.trim().toLowerCase().split(/\s+/).filter(p => p.length > 0)
        const excluded = parts.filter(isExclusion).map(p => p.slice(1))
        const query = parts.filter(p => !isExclusion(p)).join(" ")
        const scored = []

        for (const app of DesktopEntries.applications.values) {
            const name = (app.name || "").toLowerCase()
            if (!name)
                continue

            if (excluded.some(term => name.includes(term)
                    || (app.genericName || "").toLowerCase().includes(term)))
                continue

            let score = 0

            if (!query)
                score = 100
            else if (name === query)
                score = 1000
            else if (name.startsWith(query))
                score = 850
            else if (name.includes(query))
                score = 650
            else if ((app.genericName || "").toLowerCase().includes(query))
                score = 350
            else if ((app.keywords || []).some(keyword => keyword.toLowerCase().includes(query)))
                score = 300
            else if (query.length >= 2) {
                score = Fuzzy.fuzzyScore(query, name)
                if (score === 0)
                    score = Fuzzy.typoScore(query, name)
            }

            if (score > 0) {
                // Empty query: most-used apps first. With a query the bonus only
                // breaks ties within a match tier.
                const bonus = frecencyBonus(app.id)
                score += query ? Math.round(bonus * 0.6) : bonus

                scored.push({ app: app, score: score, name: name })
            }
        }

        scored.sort((a, b) => b.score - a.score || a.name.localeCompare(b.name))
        results = scored.map(result => result.app)
        list.currentIndex = results.length > 0 ? 0 : -1
    }

    function execute(entry) {
        if (entry && entry.kind)
            return executeBuiltin(entry)

        if (entry && typeof entry.execute === "function") {
            entry.execute()
            recordLaunch(entry.id)
        } else {
            return searchWeb()
        }

        root.launched()
    }

    function searchWeb() {
        const query = search.text.trim()
        if (!query || mode !== "")
            return

        Qt.openUrlExternally("https://www.google.com/search?q=" + encodeURIComponent(query))
        root.closeRequested()
    }

    Item {
        id: searchBar

        width: parent.width
        height: 60

        TextInput {
            id: search

            anchors.fill: parent
            anchors.leftMargin: root.mode !== "" ? 56 : 18
            anchors.rightMargin: root.mode === "calc" ? 30 + calcLabel.implicitWidth : 18

            verticalAlignment: TextInput.AlignVCenter
            color: Theme.fg
            selectionColor: Theme.accent
            selectedTextColor: Theme.bg

            font {
                family: Theme.fontFamily
                pixelSize: 19
                weight: Theme.fontWeight
            }

            onTextChanged: {
                root.pendingAction = ""
                root.normalizeInput()
                root.refresh()
            }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Down) {
                    if (list.count > 0)
                        list.currentIndex = (list.currentIndex + 1) % list.count
                    event.accepted = true
                } else if (event.key === Qt.Key_Up) {
                    if (list.count > 0)
                        list.currentIndex = (list.currentIndex - 1 + list.count) % list.count
                    event.accepted = true
                } else if (event.key === Qt.Key_Tab) {
                    if (root.builtinMode && list.currentItem && list.currentItem.modelData.enter)
                        root.execute(list.currentItem.modelData)
                    event.accepted = true
                } else if (event.key === Qt.Key_Backspace
                           && root.mode !== ""
                           && search.cursorPosition === 0
                           && search.selectionStart === search.selectionEnd) {
                    root.leaveMode()
                    event.accepted = true
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    if (root.mode === "calc")
                        root.copyCalc()
                    else if (list.currentItem)
                        root.execute(list.currentItem.modelData)
                    else if (!root.builtinMode)
                        root.searchWeb()
                    event.accepted = true
                } else if (event.key === Qt.Key_Escape) {
                    root.closeRequested()
                    event.accepted = true
                }
            }

            Text {
                anchors.fill: parent

                verticalAlignment: Text.AlignVCenter
                text: root.mode === "calc" ? "Calculate"
                    : root.mode === "emoji" ? "Search emoji"
                    : root.mode === "menu" ? "Choose a tool"
                    : "Search apps or the web"
                color: Theme.dim
                visible: !search.text

                font {
                    family: Theme.fontFamily
                    pixelSize: 19
                    weight: Theme.fontWeight
                }
            }
        }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 18
            anchors.verticalCenter: parent.verticalCenter

            width: 28
            horizontalAlignment: Text.AlignHCenter

            text: root.modeGlyphs[root.mode] || ""
            color: Theme.accent
            visible: root.mode !== ""

            font {
                family: Theme.fontFamily
                pixelSize: 20
                weight: Theme.fontWeight
            }
        }

        Text {
            id: calcLabel

            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter

            visible: root.mode === "calc" && text !== ""
            text: root.calcValue !== ""
                ? "= " + root.calcValue
                : (search.text.trim() !== "" ? "= ?" : "")
            color: root.calcValue !== "" ? Theme.accent : Theme.dim

            font {
                family: Theme.fontFamily
                pixelSize: 19
                weight: Theme.fontWeight
            }
        }

        Rectangle {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 14
            anchors.rightMargin: 14

            height: 1
            color: Theme.surface
            visible: root.showList
        }
    }

    Text {
        anchors.top: searchBar.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: 20

        text: root.mode === "emoji" ? "No emoji found"
            : root.builtinMode ? "No match. Try calc, emoji, shutdown or reboot"
            : "Press Enter to search the web"
        color: Theme.dim
        visible: root.showList && root.query.length > 0 && list.count === 0

        font {
            family: Theme.fontFamily
            pixelSize: 12
            weight: Theme.fontWeight
        }
    }

    ListView {
        id: list

        anchors.top: searchBar.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: root.contentMargin
        anchors.rightMargin: root.contentMargin
        anchors.topMargin: root.contentMargin
        anchors.bottomMargin: root.contentMargin

        clip: true
        spacing: root.itemSpacing
        model: root.results
        currentIndex: -1

        property real scrollTarget: 0

        highlightFollowsCurrentItem: false
        boundsBehavior: Flickable.StopAtBounds

        highlight: Rectangle {
            width: list.width
            height: root.itemHeight
            radius: root.itemRadius
            color: Theme.surface
            visible: list.currentIndex >= 0

            y: list.currentItem ? list.currentItem.y : 0

            Behavior on y {
                enabled: !list.moving && !list.flicking
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
            }
        }

        onCountChanged: {
            if (count > 0) {
                currentIndex = 0
                positionViewAtBeginning()
            } else {
                currentIndex = -1
            }
        }

        onCurrentIndexChanged: {
            wheelScroll.stop()
            if (currentIndex >= 0)
                positionViewAtIndex(currentIndex, ListView.Contain)
        }

        onContentYChanged: {
            if (!wheelScroll.running)
                scrollTarget = contentY
        }

        onMovementStarted: wheelScroll.stop()

        delegate: Rectangle {
            id: delegateRoot

            required property var modelData
            required property int index

            readonly property bool confirming: !!modelData.kind && modelData.kind === root.pendingAction

            // Only icons that really exist are used (iconPath(..., true) returns "" otherwise),
            // so the pink/black "missing icon" texture never gets drawn.
            readonly property string resolvedIcon: {
                if (modelData.kind)
                    return ""

                const own = modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""
                return own || Quickshell.iconPath("application-x-executable", true) || ""
            }

            // No usable icon at all: show the plain glyph instead.
            readonly property bool noAppIcon: !modelData.kind
                && (resolvedIcon === "" || appIcon.status === Image.Error)

            width: ListView.view.width
            height: root.itemHeight
            radius: root.itemRadius
            color: "transparent"

            Row {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 12

                Image {
                    id: appIcon

                    anchors.verticalCenter: parent.verticalCenter

                    width: 28
                    height: 28

                    source: delegateRoot.resolvedIcon
                    sourceSize: Qt.size(28, 28)
                    fillMode: Image.PreserveAspectFit
                    visible: !modelData.kind && !delegateRoot.noAppIcon
                }

                Item {
                    anchors.verticalCenter: parent.verticalCenter

                    width: 28
                    height: 28
                    visible: (modelData.glyph || "") !== "" || delegateRoot.noAppIcon

                    Text {
                        anchors.centerIn: parent

                        text: modelData.glyph || "\uf009"
                        color: delegateRoot.confirming ? Theme.accent
                            : delegateRoot.noAppIcon ? Theme.dim
                            : Theme.fg
                        opacity: modelData.kind === "emoji" ? 1 : 0.9

                        font {
                            family: Theme.fontFamily
                            pixelSize: modelData.kind === "emoji" ? 22 : 18
                            weight: Theme.fontWeight
                        }
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        text: modelData.name || ""
                        color: Theme.fg

                        font {
                            family: Theme.fontFamily
                            pixelSize: 15
                            weight: Theme.fontWeight
                        }
                    }

                    Text {
                        text: delegateRoot.confirming
                            ? "Press Enter again to confirm"
                            : (modelData.genericName || "")
                        color: delegateRoot.confirming ? Theme.accent : Theme.dim
                        visible: text.length > 0

                        font {
                            family: Theme.fontFamily
                            pixelSize: 12
                            weight: Theme.fontWeight
                        }
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onEntered: list.currentIndex = index
                onClicked: root.execute(modelData)
            }
        }
    }

    Rectangle {
        id: scrollThumb

        anchors.right: parent.right
        anchors.rightMargin: 7

        width: 3
        height: Math.max(24, list.height * list.height / Math.max(1, list.contentHeight))
        radius: width / 2
        color: Theme.surface
        opacity: 0.8

        visible: list.contentHeight > list.height + 1

        y: list.y + Math.min(1, Math.max(0, list.contentY
            / Math.max(1, list.contentHeight - list.height))) * (list.height - height)
    }

    Item {
        anchors.fill: list

        WheelHandler {
            blocking: true

            onWheel: event => {
                const maxY = Math.max(0, list.contentHeight - list.height)

                if (event.pixelDelta.y !== 0) {
                    wheelScroll.stop()
                    list.contentY = Math.max(0, Math.min(maxY, list.contentY - event.pixelDelta.y))
                    list.scrollTarget = list.contentY
                } else {
                    if (!wheelScroll.running)
                        list.scrollTarget = list.contentY

                    const delta = event.angleDelta.y / 120 * (root.itemHeight + root.itemSpacing)
                    list.scrollTarget = Math.max(0, Math.min(maxY, list.scrollTarget - delta))
                    wheelScroll.to = list.scrollTarget
                    wheelScroll.restart()
                }

                event.accepted = true
            }
        }

        NumberAnimation {
            id: wheelScroll

            target: list
            property: "contentY"
            duration: 160
            easing.type: Easing.OutCubic

            onStopped: list.scrollTarget = list.contentY
        }
    }
}
