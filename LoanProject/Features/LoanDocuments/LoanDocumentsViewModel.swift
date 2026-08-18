//
//  LoanDocumentsViewModel.swift
//  LoanProject
//

import Combine
import Foundation

/// Row shown on the documents screen.
///
/// `isDownloading` is part of the value, so the diffable data source picks the
/// spinner up as an ordinary change instead of the view controller reaching
/// into a cell. `reconfigureItems` is iOS 15+, which rules out the alternative.
struct LoanDocumentRow: Hashable {
    let id: Int
    let title: String
    let subtitle: String
    let systemImageName: String
    var isDownloading: Bool
}

/// Requirement 3: list the loan's documents, open one, or explain that there
/// are none.
final class LoanDocumentsViewModel {

    @Published private(set) var state: ViewState<[LoanDocumentRow]> = .idle

    /// Emits the local file URL of a document that is ready to preview.
    let previewDocument = PassthroughSubject<URL, Never>()
    let presentError = PassthroughSubject<APIError, Never>()

    var title: String { "Documents" }

    private let documents: [LoanDocument]
    private let repository: LoanRepository
    private let fileStore: DocumentFileStore
    private let scheduler: DispatchQueue
    private var downloadCancellable: AnyCancellable?
    private var downloadingID: Int?

    init(
        loan: Loan,
        repository: LoanRepository,
        fileStore: DocumentFileStore = DocumentFileStore(),
        scheduler: DispatchQueue = .main
    ) {
        self.documents = loan.documents
        self.repository = repository
        self.fileStore = fileStore
        self.scheduler = scheduler
    }

    func onViewDidLoad() {
        render()
    }

    func selectDocument(id: Int) {
        guard downloadingID == nil, let document = documents[safe: id] else { return }

        downloadingID = id
        render()

        downloadCancellable = repository.documentData(for: document)
            .receive(on: scheduler)
            .sink(
                receiveCompletion: { [weak self] completion in
                    guard let self = self else { return }
                    if case .failure(let error) = completion {
                        self.downloadingID = nil
                        self.render()
                        self.presentError.send(error)
                    }
                },
                receiveValue: { [weak self] data in
                    guard let self = self else { return }
                    self.downloadingID = nil
                    self.render()
                    do {
                        let url = try self.fileStore.store(data, fileName: document.fileName)
                        self.previewDocument.send(url)
                    } catch {
                        self.presentError.send(.unknown)
                    }
                }
            )
    }

    private func render() {
        guard !documents.isEmpty else {
            state = .empty(.noDocuments)
            return
        }

        let rows = documents.enumerated().map { index, document in
            LoanDocumentRow(
                id: index,
                title: document.type,
                subtitle: document.fileName,
                systemImageName: document.systemImageName,
                isDownloading: downloadingID == index
            )
        }
        state = .loaded(rows)
    }
}

private extension LoanDocument {
    var systemImageName: String {
        switch kind {
        case .image: return "photo"
        case .pdf: return "doc.richtext"
        case .other: return "doc"
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
