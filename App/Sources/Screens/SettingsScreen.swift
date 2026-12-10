import AsaCore
import SwiftUI

/// The settings of the app.
///
/// The top level only holds a few entry rows, like Aidoku's Settings:
/// the sources and the feature pages sit one tap away, and the switches
/// live inside their own pages instead of all being laid out here.
struct SettingsScreen: View {
    @Environment(AppModel.self) private var app
    @State private var startingOver = false

    /// A section header in the small grey style of the iOS Settings app,
    /// like Aidoku's. The form sets a 16-point body font on the whole list,
    /// which would otherwise make the headers look big and dark.
    private func sectionHeader(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.footnote)
            .foregroundStyle(.secondary)
    }

    var body: some View {
        NavigationStack {
            List {
                // The app's own brand card at the top, like the banner card
                // at the top of Aidoku's Settings — but only the app's own name
                // and version, no recap or promotion.
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "books.vertical.fill")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 52, height: 52)
                            .background(Palette.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("焦玛多点糖")
                                .font(Karla.font(20, .bold))
                            Text("Version \(AppInfo.version)")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                if app.libraryLocked {
                    Section {
                        Button("Start a new library", role: .destructive) { startingOver = true }
                    } header: {
                        sectionHeader("The library did not load")
                    }
                }
                Section {
                    NavigationLink { SourcesHomeScreen() } label: {
                        LabeledContent {
                            Text("\(app.library.installed.count) installed")
                        } label: {
                            Label {
                                Text("Sources")
                            } icon: {
                                SettingsIcon(systemImage: "square.stack.3d.up", color: .blue)
                            }
                        }
                    }
                    NavigationLink { MoveBooksScreen() } label: {
                        Label {
                            Text("Move books to another source")
                        } icon: {
                            SettingsIcon(systemImage: "arrow.left.arrow.right", color: .purple)
                        }
                    }
                    NavigationLink { StorageScreen() } label: {
                        Label {
                            Text("Storage")
                        } icon: {
                            SettingsIcon(systemImage: "internaldrive", color: .gray)
                        }
                    }
                    NavigationLink { TrackersScreen() } label: {
                        Label {
                            Text("Trackers")
                        } icon: {
                            SettingsIcon(systemImage: "chart.line.uptrend.xyaxis", color: .orange)
                        }
                    }
                }
                Section {
                    NavigationLink { NewChaptersSettingsView() } label: {
                        Label {
                            Text("New chapters")
                        } icon: {
                            SettingsIcon(systemImage: "bell.fill", color: .red)
                        }
                    }
                    NavigationLink { LookSettingsView() } label: {
                        Label {
                            Text("Look")
                        } icon: {
                            SettingsIcon(systemImage: "textformat.size", color: .blue)
                        }
                    }
                    NavigationLink { ReaderSettingsView() } label: {
                        Label {
                            Text("Reader")
                        } icon: {
                            SettingsIcon(systemImage: "book.fill", color: .green)
                        }
                    }
                    NavigationLink { BackupSettingsView() } label: {
                        Label {
                            Text("Backup")
                        } icon: {
                            SettingsIcon(systemImage: "externaldrive.fill", color: .orange)
                        }
                    }
                    NavigationLink { AboutSettingsView() } label: {
                        Label {
                            Text("About")
                        } icon: {
                            SettingsIcon(systemImage: "info.circle.fill", color: .gray)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .asaForm()
            .asaScreen()
            .navigationTitle("Settings")
            .confirmationDialog("Start a new library?", isPresented: $startingOver, titleVisibility: .visible) {
                Button("Start a new library", role: .destructive) { app.startNewLibrary() }
            } message: {
                Text("The new library is empty. The copy of the old file stays.")
            }
        }
    }
}

/// The new-chapter checks: the background check and the Wi-Fi-only download.
/// Like Aidoku, these switches live on their own page instead of the top level.
private struct NewChaptersSettingsView: View {
    @AppStorage(ChapterChecks.enabledKey) private var checks = false
    @AppStorage(ChapterChecks.wifiKey) private var wifiOnly = false
    @State private var message: String?

    var body: some View {
        List {
            Section {
                Toggle("Check in the background", isOn: Binding(get: { checks }, set: { on in
                    checks = on
                    ChapterChecks.schedule()
                    if on { Task { if !(await ChapterChecks.askForNotifications()) { message = String(localized: "Turn on the notifications of Asabunko in the Settings app to know about new chapters.") } } }
                }))
                Toggle("Download only on Wi-Fi", isOn: $wifiOnly)
            }
        }
        .listStyle(.insetGrouped)
        .asaForm()
        .asaScreen()
        .navigationTitle("New chapters")
        .navigationBarTitleDisplayMode(.inline)
        .alert("New chapters", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK") { message = nil }
        } message: {
            Text(message ?? "")
        }
    }
}

/// The look of the app: follow the device or pick a theme, on its own page
/// like Aidoku's Appearance page, which has a system toggle and a light/dark choice.
private struct LookSettingsView: View {
    @AppStorage(Appearance.key) private var appearance = Appearance.system
    /// The last theme the user picked by hand, so turning off "Use System Appearance"
    /// goes back to it instead of always landing on Paper.
    @AppStorage("appearance.manual") private var manual = Appearance.paper

    var body: some View {
        List {
            Section {
                Toggle("Use System Appearance", isOn: Binding(
                    get: { appearance == .system },
                    set: { on in
                        if on { appearance = .system } else { appearance = manual }
                    }
                ))
                if appearance != .system {
                    Picker("Appearance", selection: Binding(
                        get: { appearance },
                        set: { appearance = $0; manual = $0 }
                    )) {
                        Text(Appearance.paper.name).tag(Appearance.paper)
                        Text(Appearance.dark.name).tag(Appearance.dark)
                    }
                    .pickerStyle(.segmented)
                }
            }
        }
        .listStyle(.insetGrouped)
        .asaForm()
        .asaScreen()
        .navigationTitle("Look")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The reader: the reading mode and the switches for the screen and private reading,
/// on their own page like Aidoku's Reader page. The page layout below is the same
/// set of choices as the menu in the reader itself, so changing it here takes
/// effect in the reader right away.
private struct ReaderSettingsView: View {
    @Environment(AppModel.self) private var app
    @AppStorage(ReaderSettings.keepAwakeKey) private var keepAwake = true
    @AppStorage(AppModel.privateReadingKey) private var privateReading = false
    @AppStorage(PageLayout.fitKey) private var fit = PageFit.screen
    @AppStorage(PageLayout.cropKey) private var crop = false
    @AppStorage(PageLayout.spreadsKey) private var twoPages = true
    @AppStorage(PageLayout.shiftKey) private var shift = false
    @AppStorage(PageLayout.tapsKey) private var taps = TapZones.edges

    /// A section header in the small grey style of the iOS Settings app,
    /// like Aidoku's. The form sets a 16-point body font on the whole list,
    /// which would otherwise make the headers look big and dark.
    private func sectionHeader(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.footnote)
            .foregroundStyle(.secondary)
    }

    var body: some View {
        List {
            Section {
                Picker("Reading mode", selection: Binding(get: { app.library.defaultMode }, set: { app.setDefaultMode($0) })) {
                    ForEach(ReadingMode.allCases, id: \.self) { Text($0.name).tag($0) }
                }
                Toggle("Keep the screen on", isOn: $keepAwake)
                Toggle("Private reading", isOn: $privateReading)
            }
            Section {
                Picker("Fit", selection: $fit) {
                    ForEach(PageFit.allCases, id: \.self) { Text($0.name).tag($0) }
                }
                Toggle("Crop the borders", isOn: $crop)
                Toggle("Two pages on a wide screen", isOn: $twoPages)
                if twoPages { Toggle("Move the pairs by one page", isOn: $shift) }
                Picker("Taps at the edges", selection: $taps) {
                    ForEach(TapZones.allCases, id: \.self) { Text($0.name).tag($0) }
                }
            } header: {
                sectionHeader("Page layout")
            }
        }
        .listStyle(.insetGrouped)
        .asaForm()
        .asaScreen()
        .navigationTitle("Reader")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The backup: save and restore, on its own page like Aidoku's Backups page.
private struct BackupSettingsView: View {
    @Environment(AppModel.self) private var app
    @State private var exporting: BackupFile?
    @State private var restoring = false
    @State private var pending: Backup?
    @State private var message: String?

    var body: some View {
        List {
            Section {
                Button("Save a backup") {
                    do { exporting = BackupFile(data: try app.backup()) } catch { message = error.localizedDescription }
                }
                Button("Restore a backup") { restoring = true }
            }
        }
        .listStyle(.insetGrouped)
        .asaForm()
        .asaScreen()
        .navigationTitle("Backup")
        .navigationBarTitleDisplayMode(.inline)
        .fileExporter(
            isPresented: Binding(get: { exporting != nil }, set: { if !$0 { exporting = nil } }),
            document: exporting, contentType: .json,
            // The time is in the name, so a new backup does not take the place of an older one.
            defaultFilename: "焦玛多点糖 " + Self.stamp.string(from: .now)
        ) { _ in exporting = nil }
        .fileImporter(isPresented: $restoring, allowedContentTypes: [.json]) { result in
            guard case let .success(url) = result else { return }
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            do {
                pending = try Backup.decode(Data(contentsOf: url))
            } catch Backup.Failure.newer {
                message = String(localized: "A newer version of Asabunko made this backup. Update the app first.")
            } catch {
                message = String(localized: "This file is not a backup of Asabunko.")
            }
        }
        .confirmationDialog(
            "Restore the backup?",
            isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
            titleVisibility: .visible
        ) {
            Button("Restore", role: .destructive) {
                guard let backup = pending else { return }
                pending = nil
                Task {
                    let result = await app.restore(backup)
                    // An alert that comes while the dialog closes does not show, so it waits for the dialog.
                    try? await Task.sleep(for: .milliseconds(600))
                    var text = String(localized: "The backup is restored.")
                    if !result.skipped.isEmpty {
                        text += "\n\n" + String(localized: "Import these books again, because their files are not on this device:") + "\n" + result.skipped.joined(separator: "\n")
                    }
                    if !result.sources.isEmpty {
                        text += "\n\n" + String(localized: "These sources did not download. Open Settings, Sources, and install them again when you have a network:") + "\n" + result.sources.joined(separator: "\n")
                    }
                    message = text
                }
            }
        } message: {
            Text("The backup takes the place of your library and your sources. Your online books come back, and the chapters download again.")
        }
        .alert("Backup", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK") { message = nil }
        } message: {
            Text(message ?? "")
        }
    }

    /// The date and the local time of a backup, with 24 hours, such as "2026-10-23 15-04-09".
    static let stamp: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH-mm-ss"
        return formatter
    }()
}

/// The facts about the app: the version, the links, and the licenses,
/// on its own page like Aidoku's About page.
private struct AboutSettingsView: View {
    @State private var newer: String?
    @State private var showFontLicense = false

    /// A section header in the small grey style of the iOS Settings app,
    /// like Aidoku's. The form sets a 16-point body font on the whole list,
    /// which would otherwise make the headers look big and dark.
    private func sectionHeader(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.footnote)
            .foregroundStyle(.secondary)
    }

    var body: some View {
        List {
            Section {
                if let newer {
                    Link(destination: URL(string: AppInfo.repository + "/releases/latest")!) {
                        Label {
                            Text("Version \(newer) is available")
                        } icon: {
                            SettingsIcon(systemImage: "arrow.down.circle", color: .green)
                        }
                    }
                    .font(Karla.font(16, .bold))
                }
                Link(destination: URL(string: AppInfo.kofi)!) {
                    Label {
                        Text("Support the project on Ko-fi")
                    } icon: {
                        SettingsIcon(systemImage: "cup.and.saucer", color: .pink)
                    }
                }
                Link(destination: URL(string: AppInfo.repository)!) {
                    Label {
                        Text("Source code on GitHub")
                    } icon: {
                        SettingsIcon(systemImage: "chevron.left.forwardslash.chevron.right", color: .gray)
                    }
                }
                LabeledContent("Version", value: AppInfo.version)
            }
            Section {
                Text("The code is under the GPL-3.0-or-later licence. Karla, the font of the app, is under the SIL Open Font License, Version 1.1. The archives open with libarchive, under the BSD License.")
                    .foregroundStyle(Palette.textSecondary)
                Button(showFontLicense ? String(localized: "Hide the font license") : String(localized: "Show the font license")) {
                    showFontLicense.toggle()
                }
                if showFontLicense {
                    Text(Self.fontLicense)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Palette.textSecondary)
                        .textSelection(.enabled)
                }
            } header: {
                sectionHeader("Licenses")
            }
        }
        .listStyle(.insetGrouped)
        .asaForm()
        .asaScreen()
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
        .task { newer = await UpdateCheck.newerVersion() }
    }

    /// The text of the SIL Open Font License, from the file next to the font.
    static var fontLicense: String {
        guard let url = Bundle.main.url(forResource: "Karla-OFL", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8)
        else { return "SIL Open Font License, Version 1.1: https://openfontlicense.org" }
        return text
    }
}
