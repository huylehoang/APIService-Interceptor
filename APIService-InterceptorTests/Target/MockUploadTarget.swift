import Foundation
@testable import APIService_Interceptor

class MockUploadTarget: UploadTargetType {
    typealias DataType = CustomData
    var scheme: String = "https"
    var host: String = "api.example.com"
    var path: String = "/upload"
    var parameters: [String: Any]?
    var body: HTTPBody?
    var headers: [String: String]?
    var uploadData: Data = Data()
    var progressHandler: ((Double) -> Void)?
    var shouldThrowRequestError = false
    var requestError: ApiError = .unknown

    func createRequest() throws -> URLRequest {
        if shouldThrowRequestError { throw requestError }
        var components = URLComponents()
        components.scheme = scheme
        components.host = host
        components.path = path
        if let parameters = parameters {
            components.queryItems = parameters.map {
                URLQueryItem(name: $0.key, value: "\($0.value)")
            }
        }
        guard let url = components.url else { throw ApiError.invalidURL }
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.cachePolicy = .reloadIgnoringLocalCacheData
        if let headers = headers {
            for (key, value) in headers {
                request.setValue(value, forHTTPHeaderField: key)
            }
        }
        if let body = body {
            request.httpBody = body.data
        }
        return request
    }
} 
