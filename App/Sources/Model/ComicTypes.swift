import UniformTypeIdentifiers

/// The kinds of file that the importer offers. cbz/cbr use the standard comic-book UTIs; Info.plist exports the other comic archives, FB2, MOBI, and AZW3.
enum ComicTypes {
    static let all: [UTType] = {
        let declared = ["cb7", "cbt", "rar", "7z", "fb2", "mobi", "azw3"].map {
            UTType(exportedAs: "com.jiaomaduodiantang.\($0)")
        }
        return declared + [.zip, UTType("vnd.comicbook-zip"), UTType("vnd.comicbook-rar"), UTType("public.tar-archive"), .epub, .pdf, .plainText, .html, .folder].compactMap { $0 }
    }()
}
