import Foundation

protocol SessionProgressHandlerType: URLSessionTaskDelegate {
    var progressHandler: ((Double) -> Void)? { get set }
}

final class SessionProgressHandler: NSObject, SessionProgressHandlerType {
    var progressHandler: ((Double) -> Void)?

    override init() {}

    // MARK: - URLSessionDownloadDelegate methods

    // Track download progress
    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64,
        totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        if totalBytesExpectedToWrite > 0 {
            let progress = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
            progressHandler?(progress)
        }
    }
}
