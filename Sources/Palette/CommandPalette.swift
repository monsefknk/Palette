import Fuzzy
import SwiftUI

/// Something the palette can run.
public struct Command: Identifiable, Sendable {
    public let id: String
    public var title: String
    public var group: String
    public var symbol: String
    public var shortcut: String?
    public var run: @MainActor @Sendable () -> Void

    public init(_ title: String, group: String = "Commands", symbol: String = "command", shortcut: String? = nil, run: @escaping @MainActor @Sendable () -> Void = {}) {
        self.id = group + "/" + title
        self.title = title; self.group = group; self.symbol = symbol; self.shortcut = shortcut; self.run = run
    }
}

/// A ⌘K-style palette: fuzzy search, highlighted matches, arrow keys + Return, Escape to dismiss.
public struct CommandPalette: View {
    let commands: [Command]
    @Binding var isPresented: Bool
    @State private var query: String
    @State private var selection = 0
    @FocusState private var focused: Bool
    private let staticLayout: Bool

    public init(commands: [Command], isPresented: Binding<Bool>, initialQuery: String = "", staticLayout: Bool = false) {
        self.commands = commands
        _isPresented = isPresented
        _query = State(initialValue: initialQuery)
        self.staticLayout = staticLayout
    }

    private var results: [(item: Command, match: FuzzyMatch)] {
        Array(Fuzzy.rank(commands, by: query) { $0.title }.prefix(9))
    }

    public var body: some View {
        let results = results
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                if staticLayout {
                    Text(query.isEmpty ? "Type a command" : query).font(.title3)
                        .foregroundStyle(query.isEmpty ? .secondary : .primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    TextField("Type a command", text: $query)
                        .textFieldStyle(.plain).font(.title3)
                        .focused($focused)
                        .onSubmit { run(results) }
                }
                Text("esc").font(.caption.monospaced()).padding(.horizontal, 6).padding(.vertical, 2)
                    .background(.quaternary, in: .rect(cornerRadius: 4)).foregroundStyle(.secondary)
            }
            .padding(14)
            Divider()
            if results.isEmpty {
                Text("No matching commands").foregroundStyle(.secondary).frame(maxWidth: .infinity).padding(28)
            } else {
                VStack(spacing: 2) {
                    ForEach(Array(results.enumerated()), id: \.element.item.id) { index, result in
                        row(result.item, result.match, selected: index == selection)
                            .contentShape(.rect)
                            .onTapGesture { selection = index; run(results) }
                    }
                }
                .padding(6)
            }
            Divider()
            HStack(spacing: 14) {
                hint("↑↓", "navigate"); hint("↩", "run"); hint("esc", "close")
                Spacer()
                Text("\(results.count) of \(commands.count)").font(.caption).foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
        }
        .frame(width: 560)
        .background(.regularMaterial, in: .rect(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.separator))
        .shadow(color: .black.opacity(0.25), radius: 30, y: 12)
        .onAppear { focused = true }
        .onChange(of: query) { selection = 0 }
        .onKeyPress(.downArrow) { selection = min(selection + 1, max(results.count - 1, 0)); return .handled }
        .onKeyPress(.upArrow) { selection = max(selection - 1, 0); return .handled }
        .onKeyPress(.escape) { isPresented = false; return .handled }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Command palette")
    }

    private func run(_ results: [(item: Command, match: FuzzyMatch)]) {
        guard results.indices.contains(selection) else { return }
        let command = results[selection].item
        isPresented = false
        command.run()
    }

    private func row(_ command: Command, _ match: FuzzyMatch, selected: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: command.symbol).frame(width: 22).foregroundStyle(selected ? .white : .secondary)
            Text(highlight(command.title, match.positions, selected: selected))
            Text(command.group).font(.caption).foregroundStyle(selected ? Color.white.opacity(0.75) : Color.secondary)
            Spacer()
            if let shortcut = command.shortcut {
                Text(shortcut).font(.callout.monospaced()).foregroundStyle(selected ? Color.white.opacity(0.85) : Color.secondary)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 7)
        .background(selected ? Color.accentColor : .clear, in: .rect(cornerRadius: 8))
        .foregroundStyle(selected ? .white : .primary)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isSelected, .isButton] : .isButton)
    }

    private func hint(_ key: String, _ label: String) -> some View {
        HStack(spacing: 4) {
            Text(key).font(.caption.monospaced()).padding(.horizontal, 5).padding(.vertical, 1)
                .background(.quaternary, in: .rect(cornerRadius: 4))
            Text(label).font(.caption)
        }
        .foregroundStyle(.secondary)
    }

    private func highlight(_ title: String, _ positions: [Int], selected: Bool) -> AttributedString {
        var out = AttributedString()
        let marked = Set(positions)
        for (i, ch) in title.enumerated() {
            var piece = AttributedString(String(ch))
            if marked.contains(i) {
                piece.font = .body.bold()
                if !selected { piece.foregroundColor = .accentColor }
            }
            out += piece
        }
        return out
    }
}

public extension View {
    /// Shows `CommandPalette` over this view while `isPresented` is true (bind ⌘K to toggle it).
    func commandPalette(isPresented: Binding<Bool>, commands: [Command]) -> some View {
        overlay(alignment: .top) {
            if isPresented.wrappedValue {
                ZStack(alignment: .top) {
                    Color.black.opacity(0.12).ignoresSafeArea().onTapGesture { isPresented.wrappedValue = false }
                    CommandPalette(commands: commands, isPresented: isPresented).padding(.top, 80)
                }
                .transition(.opacity.combined(with: .scale(scale: 0.98, anchor: .top)))
            }
        }
        .animation(.snappy(duration: 0.18), value: isPresented.wrappedValue)
    }
}
