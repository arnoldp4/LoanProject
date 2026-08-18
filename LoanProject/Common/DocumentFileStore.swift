//
//  DocumentFileStore.swift
//  LoanProject
//

import Foundation

/// Writes downloaded documents to disk.
///
/// QuickLook previews a file URL, not raw `Data`, so downloaded bytes are
/// written to the caches directory - the system may reclaim it, and these files
/// can always be fetched again.
struct DocumentFileStore {

    private let directoryURL: URL
    private let fileManager: FileManager

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
        let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        self.directoryURL = caches.appendingPathComponent("LoanDocuments", isDirectory: true)
    }

    /// Stores `data` under `fileName` and returns the file URL.
    ///
    /// The extension is preserved because QuickLook infers the document type
    /// from it.
    func store(_ data: Data, fileName: String) throws -> URL {
        try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        let fileURL = directoryURL.appendingPathComponent(sanitized(fileName))
        try data.write(to: fileURL, options: .atomic)
        return fileURL
    }

    private func sanitized(_ fileName: String) -> String {
        let invalid = CharacterSet(charactersIn: "/\\:")
        let cleaned = fileName.components(separatedBy: invalid).joined(separator: "-")
        return cleaned.isEmpty ? "document" : cleaned
    }
}
