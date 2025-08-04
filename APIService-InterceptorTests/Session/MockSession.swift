import Foundation
@testable import APIService_Interceptor

class MockSession: Session {
    var mockDataResult: (Data, URLResponse)?
    var mockDataError: ApiError?
    var mockDownloadResult: (URL, URLResponse)?
    var mockDownloadError: ApiError?
    var mockUploadResult: (Data, URLResponse)?
    var mockUploadError: ApiError?
    
    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        if let error = mockDataError {
            throw error
        }
        guard let result = mockDataResult else {
            throw ApiError.unknown
        }
        return result
    }
    
    func download(
        for request: URLRequest,
        delegate: URLSessionTaskDelegate?
    ) async throws -> (URL, URLResponse) {
        if let error = mockDownloadError {
            throw error
        }
        guard let result = mockDownloadResult else {
            throw ApiError.unknown
        }
        return result
    }
    
    func upload(
        for request: URLRequest,
        from bodyData: Data,
        delegate: URLSessionTaskDelegate?
    ) async throws -> (Data, URLResponse) {
        if let error = mockUploadError {
            throw error
        }
        guard let result = mockUploadResult else {
            throw ApiError.unknown
        }
        return result
    }
}
