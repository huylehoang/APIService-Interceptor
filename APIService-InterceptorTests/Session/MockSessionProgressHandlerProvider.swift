import Foundation
@testable import APIService_Interceptor

class MockSessionProgressHandlerProvider: SessionProgressHandlerProviderType {
    var progressHandlerCalled = false
    var mockProgressHandler = MockSessionProgressHandler()
    
    var progressHandler: SessionProgressHandlerType {
        progressHandlerCalled = true
        return mockProgressHandler
    }
}

class MockSessionProgressHandler: NSObject, SessionProgressHandlerType {
    var progressHandler: ((Double) -> Void)?
    
    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didFinishDownloadingTo location: URL
    ) {
    }
    
    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64,
        totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        let progress = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
        progressHandler?(progress)
    }
} 
