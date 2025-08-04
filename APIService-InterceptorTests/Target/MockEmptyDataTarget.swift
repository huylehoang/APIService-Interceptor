import Foundation
@testable import APIService_Interceptor

struct MockEmptyDataTarget: EmptyDataTargetType {
    typealias DataType = EmptyData
    var scheme: String = "https"
    var host: String = "api.example.com"
    var path: String = "/test"
    var method: HTTPMethod = .get
    var parameters: [String: Any]?
    var body: HTTPBody?
    var headers: [String: String]?
}
