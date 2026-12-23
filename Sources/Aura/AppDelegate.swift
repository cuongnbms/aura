import AppKit
import AuraCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let keyWindow = KeyWindow()
    private lazy var panel = ResultPanel { [keyWindow] in keyWindow.show() }
    private lazy var services = ServiceProvider(panel: panel)
    private let settings = Settings()
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.servicesProvider = services
        NSUpdateDynamicServices()
        NSApp.mainMenu = makeMainMenu()

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = .auraMenuBar
        let menu = NSMenu()
        menu.addItem(choiceMenu("Model", labels: ClaudeModel.allCases.map(\.label),
                                selected: ClaudeModel.allCases.firstIndex(of: settings.model),
                                action: #selector(chooseModel)))
        menu.addItem(choiceMenu("Output language", labels: OutputLanguage.allCases.map(\.label),
                                selected: OutputLanguage.allCases.firstIndex(of: settings.language),
                                action: #selector(chooseLanguage)))
        menu.addItem(withTitle: "Claude API key…", action: #selector(enterKey), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Aura", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        statusItem = item
    }

    @objc private func enterKey() { keyWindow.show() }

    @objc private func chooseModel(_ sender: NSMenuItem) {
        settings.model = ClaudeModel.allCases[sender.tag]
        check(sender)
    }

    @objc private func chooseLanguage(_ sender: NSMenuItem) {
        settings.language = OutputLanguage.allCases[sender.tag]
        check(sender)
    }

    /// A submenu with a checkmark on one item. Each item's tag is its index in `labels`.
    private func choiceMenu(_ title: String, labels: [String], selected: Int?, action: Selector) -> NSMenuItem {
        let submenu = NSMenu(title: title)
        for (index, label) in labels.enumerated() {
            let item = submenu.addItem(withTitle: label, action: action, keyEquivalent: "")
            item.target = self
            item.tag = index
            item.state = index == selected ? .on : .off
        }
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.submenu = submenu
        return item
    }

    private func check(_ chosen: NSMenuItem) {
        for item in chosen.menu?.items ?? [] { item.state = item === chosen ? .on : .off }
    }

    /// The menu bar is never visible, but ⌘C, ⌘V, ⌘A and ⌘W only work through a main menu.
    private func makeMainMenu() -> NSMenu {
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        edit.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        let main = NSMenu()
        for submenu in [NSMenu(title: "Aura"), edit] {
            let item = NSMenuItem()
            item.submenu = submenu
            main.addItem(item)
        }
        return main
    }
}
