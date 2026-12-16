import AppKit
import Palette
import SwiftUI

let sampleCommands: [Command] = [
    Command("New File", group: "File", symbol: "doc.badge.plus", shortcut: "⌘N"),
    Command("Open…", group: "File", symbol: "folder", shortcut: "⌘O"),
    Command("Open Recent", group: "File", symbol: "clock.arrow.circlepath"),
    Command("Save", group: "File", symbol: "square.and.arrow.down", shortcut: "⌘S"),
    Command("Toggle Terminal", group: "View", symbol: "terminal", shortcut: "⌃`"),
    Command("Toggle Sidebar", group: "View", symbol: "sidebar.left", shortcut: "⌘0"),
    Command("Split Editor Right", group: "View", symbol: "rectangle.split.2x1", shortcut: "⌘\\"),
    Command("Go to Line…", group: "Navigate", symbol: "arrow.right.to.line", shortcut: "⌃G"),
    Command("Go to Symbol in File", group: "Navigate", symbol: "curlybraces", shortcut: "⇧⌘O"),
    Command("Git: Push", group: "Source Control", symbol: "arrow.up.circle"),
    Command("Git: Pull", group: "Source Control", symbol: "arrow.down.circle"),
    Command("Git: Create Branch…", group: "Source Control", symbol: "arrow.triangle.branch"),
    Command("Format Document", group: "Edit", symbol: "text.alignleft", shortcut: "⌥⇧F"),
    Command("Change Theme", group: "Preferences", symbol: "paintpalette"),
    Command("Reload Window", group: "Developer", symbol: "arrow.clockwise"),
]

struct DemoView: View {
    @State private var showPalette = true
    @State private var last = "Nothing yet"

    var body: some View {
        VStack(spacing: 12) {
            Text("Press ⌘K").font(.largeTitle.bold())
            Text("Last command: \(last)").foregroundStyle(.secondary)
            Button("Show palette") { showPalette.toggle() }.keyboardShortcut("k")
        }
        .frame(width: 760, height: 560)
        .commandPalette(isPresented: $showPalette, commands: sampleCommands.map { c in
            var c = c; let title = c.title; c.run = { last = title }; return c
        })
    }
}

/// `swift run PaletteDemo -snapshot out.png "query"` renders the palette to an image for the README.
let args = CommandLine.arguments
if let i = args.firstIndex(of: "-snapshot"), i + 1 < args.count {
    let query = i + 2 < args.count ? args[i + 2] : ""
    MainActor.assumeIsolated {
        let view = ZStack(alignment: .top) {
            LinearGradient(colors: [Color(red: 0.16, green: 0.17, blue: 0.24), Color(red: 0.08, green: 0.08, blue: 0.12)], startPoint: .top, endPoint: .bottom)
            CommandPalette(commands: sampleCommands, isPresented: .constant(true), initialQuery: query, staticLayout: true)
                .padding(.top, 48)
        }
        .frame(width: 680, height: query.isEmpty ? 560 : 340)
        .environment(\.colorScheme, .dark)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        if let tiff = renderer.nsImage?.tiffRepresentation, let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) {
            try? png.write(to: URL(fileURLWithPath: args[i + 1]))
            print("wrote \(args[i + 1])")
        }
    }
    exit(0)
}

struct DemoApp: App {
    var body: some Scene { WindowGroup("Palette Demo") { DemoView() }.windowResizability(.contentSize) }
}
NSApplication.shared.setActivationPolicy(.regular)
DemoApp.main()
