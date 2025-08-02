import Foundation
@testable import APIService_Interceptor

class MockTargetHandler: TargetHandlerType {
    var next: TargetHandlerType?
    var shouldThrowError = false
    var expectedError: ApiError = .unknown
    var expectedResponse = TargetResponse<String>(statusCode: 200)
    var expectedEmptyDataResponse = TargetResponse<EmptyData>(statusCode: 200)
    var expectedCustomResponse = TargetResponse<CustomData>(statusCode: 200)
    var handleCalled = false

    func handle<T: TargetType>(target: T) async throws -> TargetResponse<T.DataType> {
        handleCalled = true
        if shouldThrowError {
            throw expectedError
        }
        if T.DataType.self == EmptyData.self {
            return expectedEmptyDataResponse as! TargetResponse<T.DataType>
        } else if T.DataType.self == CustomData.self {
            return expectedCustomResponse as! TargetResponse<T.DataType>
        } else {
            return expectedResponse as! TargetResponse<T.DataType>
        }
    }

    func setNext(_ handler: TargetHandlerType) {
        next = handler
    }
}

class MockDefaultTargetHandler: TargetHandlerType {
    func handle<T: TargetType>(target: T) async throws -> TargetResponse<T.DataType> {
        throw ApiError.unknown
    }
}

class MockTargetHandler1: TargetHandlerType {
    var next: TargetHandlerType?

    func handle<T: TargetType>(target: T) async throws -> TargetResponse<T.DataType> {
        throw ApiError.unknown
    }
}

class MockTargetHandler2: TargetHandlerType {
    var next: TargetHandlerType?

    func handle<T: TargetType>(target: T) async throws -> TargetResponse<T.DataType> {
        throw ApiError.unknown
    }
}

class MockTargetHandler3: TargetHandlerType {
    var next: TargetHandlerType?
    
    func handle<T: TargetType>(target: T) async throws -> TargetResponse<T.DataType> {
        throw ApiError.unknown
    }
}
