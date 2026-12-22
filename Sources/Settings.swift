import SwiftUI
import AppKit

struct FontChoices {
    static var names: [String] { ["SF Pro Display", "Helvetica Neue", "Arial", "Avenir Next", "Georgia", "Menlo", "Times New Roman"] + NSFontManager.shared.availableFontFamilies.filter { !["SF Pro Display", "Helvetica Neue", "Arial", "Avenir Next", "Georgia", "Menlo", "Times New Roman"].contains($0) }.sorted() }
}
struct FlowLabelChips: View {
    let labels: [MailFolder]
    let remove: (MailFolder) -> Void
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(labels) { label in MessageLabelChip(label: label) { remove(label) } }
            }
        }
    }
}

private struct MessageLabelChip: View {
    @ObservedObject private var palette = PostPalette.shared
    @LocalState private var hovering = false
    let label: MailFolder
    let remove: () -> Void
    var body: some View {
        HStack(spacing: 5) {
            Text(label.name).font(PostStyle.font(size: 10, weight: .medium))
            Button(action: remove) {
                Image(systemName: "xmark").font(PostStyle.font(size: 8, weight: .semibold))
                    .frame(width: 14, height: 14).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .pointerHover()
            .opacity(hovering ? 1 : 0)
            .help("Remove \(label.name) from this message")
            .accessibilityLabel("Remove \(label.name) from this message")
        }
        .foregroundStyle(PostStyle.accent)
        .padding(.leading, 8).padding(.trailing, 5).padding(.vertical, 4)
        .background(PostStyle.selection, in: RoundedRectangle(cornerRadius: 5))
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
    }
}

struct SettingsPane: View {
    @ObservedObject private var updates = PostUpdates.shared
    @ObservedObject private var palette = PostPalette.shared
    @EnvironmentObject var store: MailStore
    @LocalState private var section = "Appearance"
    @LocalState private var shortcutQuery = ""
    @FocusState private var shortcutSearchFocused: Bool
    @LocalState private var cacheSize = ""
    @LocalState private var clearMediaPrompt = false
    private let sections = [("Appearance", "paintbrush"), ("Inbox", "tray"), ("Sorting", "sparkles"), ("Sidebar", "sidebar.left"), ("Reading", "doc.text"), ("Composing", "square.and.pencil"), ("Sending", "paperplane"), ("Notifications", "bell"), ("Shortcuts", "keyboard"), ("Storage & downloads", "externaldrive"), ("Account", "person.crop.square")]
    private func option<T>(_ key: WritableKeyPath<MailPreferences, T?>, _ fallback: T) -> Binding<T> { Binding(get: { store.preferences[keyPath: key] ?? fallback }, set: { store.preferences[keyPath: key] = $0 }) }
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Settings").font(PostStyle.font(size: 16, weight: .semibold)).padding(.bottom, 16)
                ForEach(sections, id: \.0) { name, icon in
                    Button { section = name } label: { Label(name, systemImage: icon).font(PostStyle.font(size: 12)).frame(maxWidth: .infinity, alignment: .leading).padding(10).background(section == name ? PostStyle.selection : .clear, in: RoundedRectangle(cornerRadius: 6)) }.buttonStyle(PostButtonStyle(selected: section == name))
                }
                Spacer(); Button("Done") { store.showSettings = false }.keyboardShortcut(.defaultAction)
            }.padding(20).frame(width: 205).background(PostStyle.sidebar)
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text(section).font(PostStyle.font(size: 25, weight: .semibold))
                    VStack(alignment: .leading, spacing: 18) { content }
                        .padding(22).frame(maxWidth: .infinity, alignment: .leading)
                        .background(PostStyle.surface, in: RoundedRectangle(cornerRadius: 12))
                }.frame(maxWidth: .infinity, alignment: .leading).padding(26)
            }
        }.buttonStyle(PostButtonStyle()).tint(Color(nsColor: .labelColor)).foregroundStyle(.primary).font(PostStyle.font(size: 13)).frame(width: 810, height: 730).background(PostStyle.background).preferredColorScheme(PostStyle.scheme(store.preferences.appearance))
        .onAppear { if updates.openAccount { section = "Account"; updates.openAccount = false }; store.refreshNotificationStatus(); updateCacheSize() }
        .onDisappear { store.recordingShortcut = nil }
        .postPrompt("Reset label learning?", isPresented: $store.showLearningReset, message: "This removes learned examples and the automatic-move history from this Mac. Your messages and Gmail labels stay unchanged.", actions: ["Reset", "Cancel"]) { response in if response == 0 { store.resetLabelLearning() } }
        .postPrompt("Clear downloaded media?", isPresented: $clearMediaPrompt, message: "Messages, drafts, attachments saved to Downloads, and settings stay on this Mac. Cached images and attachment downloads will load again when needed.", actions: ["Clear", "Cancel"]) { response in
            if response == 0 { store.clearDownloadedMedia(); PostImageLoader.shared.clear(); HTMLDocument.clearRenderedCache(); updateCacheSize() }
        }
    }
    @ViewBuilder private var content: some View {
        switch section {
        case "Appearance":
            fontPicker("Interface font", selection: option(\.interfaceFont, "SF Pro Display"))
            Picker("Appearance", selection: option(\.appearance, "system")) { Text("System").tag("system"); Text("Light").tag("light"); Text("Dark").tag("dark") }.pickerStyle(.segmented)
            Picker("Accent color", selection: option(\.accentColor, "blue")) { ForEach(["blue", "purple", "green", "orange", "pink", "gray", "custom"], id: \.self) { Text($0.capitalized).tag($0) } }
            if store.preferences.accentColor == "custom" {
                ColorPicker("Custom accent", selection: Binding(get: { Color(nsColor: NSColor(postHex: store.preferences.accentHex ?? "3B6EA3") ?? .systemBlue) }, set: { store.preferences.accentHex = NSColor($0).postHex }), supportsOpacity: false)
            }
            GroupBox("Message list") { VStack(alignment: .leading, spacing: 14) {
                Picker("Text size", selection: option(\.listSize, 14)) { ForEach([12.0, 14, 16, 18], id: \.self) { Text("\(Int($0)) pt").tag($0) } }
                Picker("Density", selection: option(\.listDensity, "standard")) { Text("Compact").tag("compact"); Text("Standard").tag("standard"); Text("Spacious").tag("spacious") }
                Toggle("Use bold text for unread messages", isOn: option(\.boldUnread, true))
            }.padding(8) }
        case "Inbox":
            Picker("Primary view", selection: Binding(get: { store.preferences.primaryMode ?? "wide" }, set: { store.preferences.primaryMode = $0; store.primarySettingsChanged() })) { Text("Gmail Primary category").tag("gmail"); Text("All inbox categories").tag("wide") }
            Text("Labels included in Primary").font(PostStyle.font(size: 13, weight: .semibold))
            Text("Unlabeled inbox mail is included. New labels are excluded until enabled.").font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
            ForEach(store.primaryLabelChoices) { label in Toggle(label.name, isOn: Binding(get: { store.primaryIncludedLabels.contains(label.id) }, set: { store.setPrimaryLabel(label.id, included: $0) })) }
        case "Sorting":
            Toggle("Learn from my label moves", isOn: option(\.learnLabels, true))
            Toggle("Automatically move clear matches", isOn: option(\.automaticLabeling, true)).disabled(store.preferences.learnLabels == false)
            Text("Learning stays on this Mac. Post compares sender, subject and unquoted message text with your manual choices. It needs at least three strong examples for a label; uncertain mail stays in the inbox. Sorting applies to new mail while Post is running.").font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
            Text("\(store.labelLearning.examples.count) learned examples").font(PostStyle.font(size: 13, weight: .medium))
            HStack {
                Button("Learn from labeled mail") { store.learnExistingLabels() }.disabled(store.preferences.learnLabels == false)
                Button("Reset learning…") { store.showLearningReset = true }.disabled(store.labelLearning.examples.isEmpty)
            }
            Text("Learn from labeled mail uses downloaded messages in their current labels. Use it when those labels are already organized correctly.").font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
            Text("Automatic sorting destinations").font(PostStyle.font(size: 13, weight: .semibold))
            ForEach(store.learningTargets) { label in
                Toggle(label.name, isOn: Binding(get: { store.allowedAutomaticLabels.contains(label.id) }, set: { enabled in
                    var values = store.allowedAutomaticLabels
                    if enabled { values.insert(label.id) } else { values.remove(label.id) }
                    store.preferences.automaticLabelTargets = values
                }))
            }
            if !store.labelLearning.recentMoves.isEmpty {
                Text("Recent automatic moves").font(PostStyle.font(size: 13, weight: .semibold))
                ForEach(store.labelLearning.recentMoves) { move in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(move.subject).lineLimit(2)
                            Text(store.folders.first { $0.id == move.target }?.name ?? "Removed label").font(PostStyle.font(size: 11)).foregroundStyle(PostStyle.secondary)
                        }
                        Spacer()
                        Button("Undo") { store.undoAutomaticMove(move) }.disabled(!store.messages.contains { $0.id == move.messageID && $0.labels.contains(move.target) && $0.labels.isDisjoint(with: ["TRASH", "SPAM"]) })
                    }.padding(10).background(PostStyle.subtle, in: RoundedRectangle(cornerRadius: 8))
                }
            }
        case "Sidebar":
            Toggle("Show numbered badges", isOn: option(\.sidebarBadges, true))
            Picker("Sidebar counts", selection: $store.preferences.totalCounts) { Text("Unread").tag(false); Text("Total").tag(true) }.pickerStyle(.segmented)
            Text("Label order and visibility").font(PostStyle.font(size: 13, weight: .semibold))
            Text("Drag a handle to reorder. Primary stays first. Hidden labels stay in Gmail.").font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
            ForEach(store.orderedSidebarLabels.filter { $0.id != "primary" }) { label in
                HStack {
                    Toggle(label.name, isOn: Binding(get: { !(store.preferences.hiddenSidebarLabels ?? []).contains(label.id) }, set: { store.setSidebarLabel(label.id, visible: $0) }))
                    Image(systemName: "line.3.horizontal").foregroundStyle(.secondary).frame(width: 28, height: 30).contentShape(Rectangle()).background(MailDragSurface(payload: "post-label:" + label.id, title: label.name)).help("Drag to reorder")
                }.padding(9).background(PostStyle.subtle, in: RoundedRectangle(cornerRadius: 8))
                    .modifier(LabelDropTarget(id: label.id, height: 48, store: store, acceptsMessages: false))
            }
        case "Reading":
            Text("Original email formatting is preserved by default. Font and color overrides are optional.").font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
            Toggle("Use custom fonts for email content", isOn: option(\.customEmailFonts, false))
            Toggle("Use app colors for email content", isOn: option(\.customEmailColors, false))
            Text("Off preserves each email’s original colors and layout.").font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
            Toggle("Group messages into conversations", isOn: option(\.groupConversations, true))
            Toggle("Mark opened messages as read", isOn: $store.preferences.markRead)
            Picker("Mark as read after", selection: option(\.readDelay, 0)) { Text("Immediately").tag(0); ForEach([1, 3, 5, 10, 30], id: \.self) { Text("\($0) seconds").tag($0) } }.disabled(!store.preferences.markRead)
            fontPicker("Reading font", selection: option(\.readingFont, "SF Pro Display")).disabled(store.preferences.customEmailFonts != true)
            Picker("Reading text size", selection: option(\.readingSize, 15)) { ForEach([12.0,14,15,16,18,20,24], id: \.self) { Text("\(Int($0)) pt").tag($0) } }
            Toggle("Load remote images automatically", isOn: $store.preferences.remoteImages)
        case "Composing":
            fontPicker("Default font", selection: option(\.composerFont, "SF Pro Display"))
            Picker("Default text size", selection: option(\.composerSize, 14)) { ForEach([12.0,14,16,18,20,24], id: \.self) { Text("\(Int($0)) pt").tag($0) } }
            Picker("Text color", selection: option(\.composerColor, "default")) { Text("Default").tag("default"); Text("Blue").tag("blue"); Text("Gray").tag("gray"); Text("Red").tag("red"); if let value = store.preferences.composerColor, NSColor(postHex: value) != nil { Text("Custom").tag(value) } }
            ColorPicker("Custom text color", selection: Binding(get: { Color(nsColor: NSColor(postHex: store.preferences.composerColor ?? "000000") ?? .textColor) }, set: { store.preferences.composerColor = NSColor($0).postHex }), supportsOpacity: false)
            Picker("Line spacing", selection: option(\.composerSpacing, 3)) { Text("Tight").tag(0.0); Text("Standard").tag(3.0); Text("Relaxed").tag(6.0) }
            Text("Formatting controls are also available in each composer.").font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
            Text("Signature").font(PostStyle.font(size: 13, weight: .semibold))
            TextEditor(text: $store.preferences.signature).font(PostStyle.font(size: 12)).frame(height: 120).padding(8).background(PostStyle.subtle, in: RoundedRectangle(cornerRadius: 8))
        case "Sending":
            Picker("Undo Send delay", selection: option(\.undoSendDelay, 5)) { Text("Off").tag(0); ForEach([5,10,20,30], id: \.self) { Text("\($0) seconds").tag($0) } }
            Text("Send waits for this delay. Undo Send returns the message to the composer.").font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
            Text("Scheduled sending").font(PostStyle.font(size: 13, weight: .semibold))
            Text("Choose Send later in the composer. Queued mail stays on this Mac and appears in Drafts. Opening a queued draft cancels its schedule. Post must be running; overdue mail sends after reopening.").font(PostStyle.font(size: 12)).foregroundStyle(.secondary)
        case "Notifications":
            Toggle("Show new-mail notifications", isOn: $store.preferences.notifications).onChange(of: store.preferences.notifications) { _, value in if value { store.enableNotifications() } }
            Picker("Notify me about", selection: option(\.notificationScope, "primary")) { Text("Primary inbox").tag("primary"); Text("All mail").tag("all"); Text("Selected labels").tag("labels") }
            if store.preferences.notificationScope == "labels" {
                ForEach(store.primaryLabelChoices) { label in Toggle(label.name, isOn: Binding(get: { (store.preferences.notificationLabels ?? []).contains(label.id) }, set: { enabled in var ids = store.preferences.notificationLabels ?? []; if enabled { ids.insert(label.id) } else { ids.remove(label.id) }; store.preferences.notificationLabels = ids })) }
            }
            TextField("Sender allowlist, separated by commas", text: option(\.notificationSenders, ""))
            Text("Leave the allowlist empty for all senders. Spam and Trash never notify.").font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
            Toggle("Quiet hours", isOn: option(\.quietHours, false))
            if store.preferences.quietHours == true {
                HStack { Picker("From", selection: option(\.quietStart, 22)) { ForEach(0..<24) { Text(String(format: "%02d:00", $0)).tag($0) } }; Picker("Until", selection: option(\.quietEnd, 8)) { ForEach(0..<24) { Text(String(format: "%02d:00", $0)).tag($0) } } }
            }
            Toggle("Play a sound", isOn: option(\.notificationSound, true))
            Picker("New message sound", selection: Binding(get: { store.preferences.notificationSoundName ?? "Submarine" }, set: { value in
                store.preferences.notificationSoundName = value
                store.previewNewMailSound(value)
            })) {
                ForEach(NewMailSound.choices, id: \.file) { sound in Text(sound.name).tag(sound.file) }
                Text("System default").tag("default")
            }.disabled(!(store.preferences.notificationSound ?? true))

            Toggle("Show sender", isOn: option(\.showNotificationSender, true))
            Toggle("Show subject", isOn: option(\.showNotificationSubject, true))
            Toggle("Show message excerpt", isOn: option(\.showNotificationBody, false))
            Toggle("Show banners while Post is active", isOn: option(\.notificationForeground, false))
            Text(store.notificationStatus).font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
            Text(store.notificationTestStatus).font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
            HStack { Button("Test notification") { store.testNotification() }; Button("macOS notification settings") { store.openNotificationSettings() } }
            Text("Post checks every minute while running. Quiet-hour messages do not generate delayed banners.").font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
        case "Shortcuts":
            Toggle("Show shortcut hints below the message panes", isOn: option(\.showShortcutHints, true))
            Text("Record a shortcut. Menus and hints update immediately.").font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
            shortcutSearch
            let query = shortcutQuery.trimmingCharacters(in: .whitespacesAndNewlines)
            let actions = Shortcut.names.filter { query.isEmpty || $0.1.localizedStandardContains(query) }
            let labels = store.sidebarLabels.filter { query.isEmpty || $0.name.localizedStandardContains(query) }
            ForEach(actions, id: \.0) { action, name in
                shortcutRow(name, key: action, shortcut: store.preferences.shortcuts[action])
            }
            if query.isEmpty || !labels.isEmpty {
                Text("Label navigation").font(PostStyle.font(size: 13, weight: .semibold))
                Text("Command shortcuts work with no selected message, composer, or text field. Hold Command to see each label’s key.").font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
                ForEach(labels) { label in
                    shortcutRow(label.name, key: "label:" + label.id, shortcut: store.shortcutLabels().first { $0.0.id == label.id }?.1)
                }
            }
            if actions.isEmpty && labels.isEmpty {
                Text("No matching shortcuts.").font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
            }
            Button("Restore shortcut defaults") { store.preferences.shortcuts = Shortcut.defaults; store.preferences.labelShortcuts = nil; store.recordingShortcut = nil }
        case "Storage & downloads":
            Picker("Cache mode", selection: option(\.cacheMode, "balanced")) { Text("Balanced (default)").tag("balanced"); Text("Faster, more storage").tag("fast") }
            Text("Balanced keeps up to 40 rendered emails and a 128 MB image cache, and preloads the first two conversations. Faster keeps up to 120 rendered emails, a 1 GB image cache, preloads more nearby conversations, and caches up to 20 MB of attachments per opened thread.").font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
            Text("Local mail and media: " + cacheSize).font(PostStyle.font(size: 12))
            HStack { Button("Refresh size") { updateCacheSize() }; Button("Clear downloaded media…") { clearMediaPrompt = true } }
            Text("Messages and drafts remain available offline in both modes. Faster mode uses more memory and Gmail requests.").font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
            Divider()
            Text("Attachment download location").font(PostStyle.font(size: 13, weight: .semibold))
            Text(store.downloadDirectory.path).font(PostStyle.font(size: 11)).textSelection(.enabled)
            HStack { Button("Choose folder…") { store.chooseDownloadDirectory() }; Button("Use Downloads") { store.preferences.downloadDirectory = nil }; Button("Show in Finder") { NSWorkspace.shared.open(store.downloadDirectory) } }
        default:
            GroupBox("Updates") {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Post \(PostUpdates.version) · Build \(PostUpdates.build)")
                    Toggle("Check for updates automatically", isOn: Binding(get: { updates.automaticChecks }, set: { updates.automaticChecks = $0 }))
                    Toggle("Download and install updates automatically", isOn: Binding(get: { updates.automaticInstallation }, set: { updates.automaticInstallation = $0 }))
                    Button(updates.checking ? "Checking…" : "Check for updates") { Task { await updates.check() } }.disabled(updates.checking)
                    if !updates.status.isEmpty { Text(updates.status).font(PostStyle.font(size: 12)) }
                    if let url = updates.releaseURL { Link("View release", destination: url) }
                }.frame(maxWidth: .infinity, alignment: .leading).padding(8)
            }
            Text(store.connected ? store.account : "No Gmail account connected").font(PostStyle.font(size: 13, weight: .semibold)).textSelection(.enabled)
            if store.connected { Button("Disconnect Gmail") { store.disconnect() } }
            else {
                Text("Import your Google Desktop OAuth client, then sign in using your browser.").font(PostStyle.font(size: 11))
                Button(store.hasClient ? "Replace Google client…" : "Import Google client…") { store.importOAuth() }
                Button("Sign in with Google") { store.signIn() }.buttonStyle(.borderedProminent).disabled(!store.hasClient || store.busy)
                Button("Open setup guide") { if let url = Bundle.main.url(forResource: "Setup", withExtension: "md") { NSWorkspace.shared.open(url) } }
            }
            Text("Sign-in stays in macOS Keychain. Cached mail and drafts stay on this Mac.").font(PostStyle.font(size: 12)).foregroundStyle(PostStyle.secondary)
        }
    }
    private func fontPicker(_ title: String, selection: Binding<String>) -> some View { Picker(title, selection: selection) { ForEach(FontChoices.names, id: \.self) { Text($0).tag($0) } } }
    private var shortcutSearch: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(PostStyle.secondary).accessibilityHidden(true)
            TextField("Search shortcuts", text: $shortcutQuery)
                .textFieldStyle(.plain)
                .focused($shortcutSearchFocused)
            if !shortcutQuery.isEmpty {
                Button {
                    shortcutQuery = ""
                    shortcutSearchFocused = true
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(PostStyle.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear shortcut search")
                .help("Clear shortcut search")
            }
        }
        .font(PostStyle.font(size: 12))
        .padding(8)
        .background(PostStyle.subtle, in: RoundedRectangle(cornerRadius: 6))
        .disabled(store.recordingShortcut != nil)
    }

    private func shortcutRow(_ title: String, key: String, shortcut: Shortcut?) -> some View {
        HStack { Text(title).font(PostStyle.font(size: 12)); Spacer(); Text(shortcut?.display ?? "").font(PostStyle.font(size: 11, weight: .medium)).padding(6).background(PostStyle.subtle, in: RoundedRectangle(cornerRadius: 5)); Button(store.recordingShortcut == key ? "Press keys…" : "Record") { shortcutSearchFocused = false; store.recordingShortcut = key }.font(PostStyle.font(size: 11)) }
    }
    private func updateCacheSize() { cacheSize = ByteCountFormatter.string(fromByteCount: store.cacheBytes, countStyle: .file) }
}
