import AsaCore
import SwiftUI

/// The local files of the device, built in like Aidoku's local files source:
/// no source to install, the app opens and the files are here.
/// A book from a file has no online source, so `origin == nil` marks it.
/// Import reuses the same chain as the Library: the file picker, then
/// `AppModel.importItems`, then `BookImporter`.
struct LocalFilesScreen: View {
    @Environment(AppModel.self) private var app
    @State private var importing = false
    @State private var reading: Book?
    @State private var deleting: Book?

    private let columns = [GridItem(.adaptive(minimum: 104, maximum: 160), spacing: 16, alignment: .top)]

    /// The books from files, the newest first.
    private var localBooks: [Book] {
        app.library.recentlyAdded.filter { $0.origin == nil }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Button("导入本地文件") { presentImporter() }.buttonStyle(PillButtonStyle())
                if localBooks.isEmpty {
                    EmptyArt(covers: [], title: "还没有本地文件", text: nil)
                        .card()
                } else {
                    LazyVGrid(columns: columns, spacing: 22) {
                        ForEach(localBooks) { book in
                            Button { reading = book } label: { LocalBookTile(book: book, cover: app.cover(of: book)) }
                                .buttonStyle(.plain)
                                .contextMenu { menu(for: book) }
                        }
                    }
                }
            }
            .padding(.horizontal, gutter)
            .padding(.bottom, 32)
        }
        .asaScreen()
        .navigationTitle("本地文件")
        .navigationBarTitleDisplayMode(.inline)
        .overlay(alignment: .bottom) { importBanner }
        .fileImporter(isPresented: $importing, allowedContentTypes: ComicTypes.all, allowsMultipleSelection: true) { result in
            importing = false
            guard case let .success(urls) = result else {
                // A tap on Cancel is not a failure, so it stays quiet.
                if case let .failure(error) = result, (error as NSError).code != NSUserCancelledError {
                    app.fault = String(localized: "Could not open the file picker.")
                }
                return
            }
            Task {
                await app.importItems(urls)
                // An alert that comes while the picker closes does not show, so it waits for the picker.
                if let fault = app.fault {
                    app.fault = nil
                    try? await Task.sleep(for: .milliseconds(600))
                    app.fault = fault
                }
            }
        }
        .fullScreenCover(item: $reading) { book in
            switch book.format {
            case .comic, .pdf: ReaderScreen(bookID: book.id)
            case .novel: NovelReaderScreen(bookID: book.id)
            case .series: SeriesReaderScreen(bookID: book.id)
            }
        }
        .confirmationDialog(
            "Delete \(deleting?.title ?? "")?",
            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let deleting { app.delete(deleting) }
                deleting = nil
            }
        } message: {
            Text("The book and its progress leave the library. A file that you imported stays where it is.")
        }
    }

    /// Opens the file picker. Setting it true again while it is still true does nothing, so it goes false first and true on the next run loop.
    private func presentImporter() {
        importing = false
        DispatchQueue.main.async { importing = true }
    }

    @ViewBuilder
    private func menu(for book: Book) -> some View {
        Button { reading = book } label: { Label("Read", systemImage: "book") }
        Button(role: .destructive) { deleting = book } label: { Label("Delete", systemImage: "trash") }
    }

    @ViewBuilder
    private var importBanner: some View {
        if let importing = app.importing {
            HStack(spacing: 10) {
                ProgressView()
                Text("Importing \(min(importing.done + 1, importing.total)) of \(importing.total)")
                    .font(Karla.font(15, .medium))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Palette.surfaceHigh, in: Capsule())
            .overlay(Capsule().stroke(Palette.outline, lineWidth: 0.5))
            .padding(.bottom, 12)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}

/// A cover with its title in the grid, and the name of the file it came from.
private struct LocalBookTile: View {
    let book: Book
    let cover: URL

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            CoverView(url: cover, title: book.title)
                .overlay(alignment: .topTrailing) {
                    if book.finished {
                        Image(systemName: "checkmark.circle.fill")
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(Palette.onAccent, Palette.accent)
                            .font(.system(size: 20))
                            .padding(6)
                    }
                }
            Text(book.title)
                .font(Karla.font(14, .bold))
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            Text(book.fileName).font(Karla.font(12)).foregroundStyle(Palette.textSecondary).lineLimit(1)
            if book.lastRead != nil && !book.finished {
                ProgressLine(value: book.progress)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(book.finished ? "Finished" : "")
    }
}
