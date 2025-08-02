import Foundation
@testable import APIService_Interceptor

final class MockTargetHandlerProvider: TargetHandlerProviderType {
    var mockHandler: MockTargetHandler!
    var handler: TargetHandlerType {
        return mockHandler
    }

    init() {
        mockHandler = MockTargetHandler()
    }
} 
