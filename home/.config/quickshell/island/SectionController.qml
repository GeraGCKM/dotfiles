import QtQuick

// Solo estado y navegación de secciones. No dibuja nada.
QtObject {
    required property var sections
    required property string home

    readonly property int count: sections.length
    readonly property int homeIndex: Math.max(0, sections.indexOf(home))
    property int currentIndex: homeIndex
    readonly property string current: sections[currentIndex] ?? home
    readonly property bool atHome: currentIndex === homeIndex

    function goTo(i) { currentIndex = Math.max(0, Math.min(count - 1, i)) }
    function goToName(name) { const i = sections.indexOf(name); if (i >= 0) goTo(i) }
    function next() { goTo(currentIndex + 1) }
    function prev() { goTo(currentIndex - 1) }
    function goHome() { goTo(homeIndex) }
}
