import Foundation
@testable import APIService_Interceptor

class MockDataDecoder: DataDecoderType {
    var mockDecodedData: CustomData?
    var mockError: ApiError?

    func decode<T>(data: Data) throws -> T? where T: Decodable {
        if let mockError = mockError {
            throw mockError }
        if let mockDecodedData = mockDecodedData as? T {
            return mockDecodedData
        }
        if T.self == EmptyData.self {
            return EmptyData() as? T
        }
        return nil
    }
}
