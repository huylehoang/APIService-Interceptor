import Foundation

enum HTTPMethod: String, Equatable {
    case get, post, put, delete
}

enum HTTPBody {
    case parameters([String: Any], contentType: String = "application/json")
    case data(Data, contentType: String = "application/json")

    var data: Data? {
        switch self {
        case .parameters(let parameters, _):
            try? JSONSerialization.data(withJSONObject: parameters)
        case .data(let data, _):
            data
        }
    }

    var contentType: String? {
        switch self {
        case .parameters(_, let contentType): contentType
        case .data(_, let contentType): contentType
        }
    }
}

struct TargetResponse<T: Decodable> {
    let response: T?
    let data: Data?
    let statusCode: Int

    init(response: T? = nil, data: Data? = nil, statusCode: Int) {
        self.response = response
        self.data = data
        self.statusCode = statusCode
    }
}

protocol TargetType {
    associatedtype DataType: Decodable
    var scheme: String { get set }
    var host: String { get set }
    var path: String { get set }
    var method: HTTPMethod { get set }
    var parameters: [String: Any]? { get set }
    var body: HTTPBody? { get set }
    var headers: [String: String]? { get set }
    func createRequest() throws -> URLRequest
}

extension TargetType {
    static func defaultScheme() -> String { "https" }
    static func defaultHost() -> String { Config.domain }
    static func defaultPath() -> String { "" }
    static func defaultMethod() -> HTTPMethod { .get }
    static func defaultParameters() -> [String: Any]? { nil }
    static func defaultBody() -> HTTPBody? { nil }
    static func defaultHeaders() -> [String: String]? { nil }

    // Function to compute URLRequest
    func createRequest() throws -> URLRequest {
        guard let urlString, let url = URL(string: urlString) else {
            throw ApiError.invalidURL
        }
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.httpMethod = method.rawValue
        encodeBody(in: &request)
        encodeHeaders(in: &request)
        return request
    }

    mutating func setValue(_ value: String, forHeaderField field: String) {
        if headers == nil {
            headers = [:]
        }
        headers?[field] = value
    }

    mutating func setValue(_ value: String, forParameterField field: String) {
        if parameters == nil {
            parameters = [:]
        }
        parameters?[field] = value
    }

    mutating func setValue(_ value: String, forBodyParameterField field: String) {
        if body == nil {
            body = .parameters([:])
        }
        if case .parameters(var parameters, let contentType) = body {
            parameters[field] = value
            body = .parameters(parameters, contentType: contentType)
        }
    }
}

private extension TargetType {
    var urlString: String? {
        var urlComponents = URLComponents()
        urlComponents.scheme = scheme
        urlComponents.host = host
        urlComponents.path = path
        urlComponents.queryItems = parameters?.queryItems
        return urlComponents.string
    }

    // Encoding for JSON body parameters
    func encodeBody(in request: inout URLRequest) {
        if let data = body?.data {
            request.httpBody = data
        }
        if let contentType = body?.contentType {
            request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
    }

    func encodeHeaders(in request: inout URLRequest) {
        headers?.forEach { request.setValue($0.value, forHTTPHeaderField: $0.key) }
    }
}

private extension [String: Any] {
    var queryItems: [URLQueryItem] {
        map { URLQueryItem(name: $0.key, value: "\($0.value)") }
    }
}
