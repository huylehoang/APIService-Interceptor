import Foundation
@testable import APIService_Interceptor

final class MockDownloadTarget: DownloadTargetType {
    typealias DataType = EmptyData
    var scheme: String = "https"
    var host: String = "api.example.com"
    var path: String = "/download"
    var method: HTTPMethod = .get
    var parameters: [String: Any]? = [:]
    var body: HTTPBody? = nil
    var headers: [String: String]? = [:]
    var destinationURL: URL = URL(fileURLWithPath: "/downloads/file.pdf")
    var progressHandler: ((Double) -> Void)?

    init(
        scheme: String = "https",
        host: String = "api.example.com",
        path: String = "/download",
        method: HTTPMethod = .get,
        parameters: [String: Any]? = [:],
        body: HTTPBody? = nil,
        headers: [String: String]? = [:],
        destinationURL: URL = URL(fileURLWithPath: "/downloads/file.pdf"),
        progressHandler: ((Double) -> Void)? = nil
    ) {
        self.scheme = scheme
        self.host = host
        self.path = path
        self.method = method
        self.parameters = parameters
        self.body = body
        self.headers = headers
        self.destinationURL = destinationURL
        self.progressHandler = progressHandler
    }

    func createRequest() throws -> URLRequest {
        var components = URLComponents()
        components.scheme = scheme
        components.host = host
        components.path = path
        if let parameters = parameters {
            components.queryItems = parameters.map {
                URLQueryItem(name: $0.key, value: "\($0.value)")
            }
        }
        guard let url = components.url else {
            throw ApiError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        headers?.forEach { request.setValue($0.value, forHTTPHeaderField: $0.key) }
        if let body = body {
            request.httpBody = body.data
            if let contentType = body.contentType {
                request.setValue(contentType, forHTTPHeaderField: "Content-Type")
            }
        }
        return request
    }
} 
