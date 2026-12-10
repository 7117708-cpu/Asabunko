import SwiftUI
import UniformTypeIdentifiers
import UIKit

/// A UIKit document picker, wrapped for SwiftUI.
///
/// The SwiftUI `.fileImporter` modifier does not present on the Library
/// screen: it shares its presentation with the sheet, the full-screen
/// reader, the confirmation dialog, and the RootView alert, and its flag
/// gets stuck so later taps do nothing. A plain `.sheet` with the UIKit
/// picker avoids that path entirely. Sharing a file into the app from the
/// Files app already works, so only the in-app picker needed replacing.
struct DocumentPicker: UIViewControllerRepresentable {
    /// The sheet that shows the picker. The coordinator closes it when the
    /// user picks files or taps Cancel.
    var isPresented: Binding<Bool>

    /// Called with the URLs the user picked. Not called on Cancel.
    var onPick: ([URL]) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        // asCopy: false gives security-scoped URLs to the files themselves,
        // the same as `.fileImporter` did; `importItems` opens the scope.
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: ComicTypes.all, asCopy: false)
        picker.allowsMultipleSelection = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(isPresented: isPresented, onPick: onPick)
    }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        var isPresented: Binding<Bool>
        var onPick: ([URL]) -> Void

        init(isPresented: Binding<Bool>, onPick: @escaping ([URL]) -> Void) {
            self.isPresented = isPresented
            self.onPick = onPick
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            isPresented.wrappedValue = false
            onPick(urls)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            // A tap on Cancel is not a failure, so it stays quiet.
            isPresented.wrappedValue = false
        }
    }
}
