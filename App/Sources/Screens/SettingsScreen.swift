import AsaCore
import SwiftUI

/// The look, the reader, and the facts about the app.
struct SettingsScreen: View {
    @Environment(AppModel.self) private var app
    @AppStorage(Appearance.key) private var appearance = Appearance.system
    @State private var showFontLicense = false
    @State private var newer: String?
    @State private var exporting: BackupFile?
    @State private var restoring = false
    @State private var pending: Backup?
    @State private var message: String?
    @State private var startingOver = false
    @AppStorage(ReaderSettings.keepAwakeKey) private var keepAwake = true
    @AppStorage(AppModel.privateReadingKey) private var privateReading = false
    @AppStorage(ChapterChecks.enabledKey) private var checks = false
    @AppStorage(ChapterChecks.wifiKey) private var wifiOnly = false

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
                // at the top of Aidoku's Settings — but only Asabunko's name
                // and version, no recap or promotion.
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "books.vertical.fill")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 52, height: 52)
                            .background(Palette.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Asabunko")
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
                    Toggle("Check in the background", isOn: Binding(get: { checks }, set: { on in
                        checks = on
                        ChapterChecks.schedule()
                        if on { Task { if !(await ChapterChecks.askForNotifications()) { message = String(localized: "Turn on the notifications of Asabunko in the Settings app to know about new chapters.") } } }
                    }))
                    Toggle("Download only on Wi-Fi", isOn: $wifiOnly)
                } header: {
                    sectionHeader("New chapters")
                }
                Section {
                    Picker("Appearance", selection: $appearance) {
                        ForEach(Appearance.allCases) { Text($0.name).tag($0) }
                    }
                } header: {
                    sectionHeader("Look")
                }
                Section {
                    Picker("Reading mode", selection: Binding(get: { app.library.defaultMode }, set: { app.setDefaultMode($0) })) {
                        ForEach(ReadingMode.allCases, id: \.self) { Text($0.name).tag($0) }
                    }
                    Toggle("Keep the screen on", isOn: $keepAwake)
                    Toggle("Private reading", isOn: $privateReading)
                } header: {
                    sectionHeader("Reader")
                }
                Section {
                    Button("Save a backup") {
                        do { exporting = BackupFile(data: try app.backup()) } catch { message = error.localizedDescription }
                    }
                    Button("Restore a backup") { restoring = true }
                } header: {
                    sectionHeader("Backup")
                }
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
                } header: {
                    sectionHeader("About")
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
            .navigationTitle("Settings")
                        .task { newer = await UpdateCheck.newerVersion() }
            .fileExporter(
                isPresented: Binding(get: { exporting != nil }, set: { if !$0 { exporting = nil } }),
                document: exporting, contentType: .json,
                // The time is in the name, so a new backup does not take the place of an older one.
                defaultFilename: "Asabunko " + Self.stamp.string(from: .now)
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
            .confirmationDialog("Start a new library?", isPresented: $startingOver, titleVisibility: .visible) {
                Button("Start a new library", role: .destructive) { app.startNewLibrary() }
            } message: {
                Text("The new library is empty. The copy of the old file stays.")
            }
            .alert("Backup", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                Button("OK") { message = nil }
            } message: {
                Text(message ?? "")
            }
        }
    }

    /// The date and the local time of a backup, with 24 hours, such as "2026-10-23 15-04-09".
    static let stamp: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH-mm-ss"
        return formatter
    }()

    /// The text of the SIL Open Font License, from the file next to the font.
    static var fontLicense: String {
        guard let url = Bundle.main.url(forResource: "Karla-OFL", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8)
        else { return "SIL Open Font License, Version 1.1: https://openfontlicense.org" }
        return text
    }
}
