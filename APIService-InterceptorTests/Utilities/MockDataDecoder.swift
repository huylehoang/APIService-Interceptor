import Foundation
@testable import APIService_Interceptor

class MockDataDecoder: DataDecoderType {
    var mockDecodedData: CustomData?
    var mockError: ApiError?
    var decodeCalled = false

    func decode<T>(data: Data) throws -> T? where T: Decodable {
        decodeCalled = true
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
