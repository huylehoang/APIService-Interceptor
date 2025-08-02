import Foundation

protocol DownloadTargetType: AnyObject, EmptyDataTargetType {
    var destinationURL: URL { get set }
    var progressHandler: ((Double) -> Void)? { get set }
}

extension DownloadTargetType {
    var method: HTTPMethod {
        get {.get }
        set {}
    }
}

protocol FileManagerType {
    func fileExists(atPath path: String) -> Bool
    func removeItem(at url: URL) throws
    func moveItem(at srcURL: URL, to dstURL: URL) throws
}

extension FileManager: FileManagerType {}

final class DownloadTargetHandler: TargetHandlerType {
    private let sessionProvider: SessionProviderType
    private let progressHandlerProvider: SessionProgressHandlerProviderType
    private let fileManager: FileManagerType
    var next: TargetHandlerType?

    init(
        sessionProvider: SessionProviderType = SessionProvider.shared,
        progressHandlerProvider: SessionProgressHandlerProviderType =
        SessionProgressHandlerProvider(),
        fileManager: FileManagerType = FileManager.default
    ) {
        self.sessionProvider = sessionProvider
        self.progressHandlerProvider = progressHandlerProvider
        self.fileManager = fileManager
    }

    func handle<T: TargetType>(target: T) async throws -> TargetResponse<T.DataType> {
        guard let target = target as? any DownloadTargetType else {
            return try await nextHandle(target: target)
        }
        let request = try target.createRequest()
        let session = sessionProvider.session(for: .background)
        // Assign the progress handler to track download progress
        let progressHandler = progressHandlerProvider.progressHandler
        target.progressHandler = progressHandler.progressHandler
        // Start the download task
        let (tempURL, response) = try await session.download(
            for: request,
            delegate: progressHandler
        )
        // Move the downloaded file to the destination URL
        if fileManager.fileExists(atPath: target.destinationURL.path) {
            try fileManager.removeItem(at: target.destinationURL)
        }
        try fileManager.moveItem(at: tempURL, to: target.destinationURL)
        // Remove the temporary file
        try fileManager.removeItem(at: tempURL)
        guard let response = response as? HTTPURLResponse else {
            throw ApiError.badServerResponse
        }
        return TargetResponse(response: EmptyData() as? T.DataType, statusCode: response.statusCode)
    }
}
