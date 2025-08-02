import Foundation
@testable import APIService_Interceptor

class MockSessionProvider: SessionProviderType {
    var sessionType: SessionType = .background
    var mockSession = MockSession()

    func session(for type: SessionType) -> Session {
        sessionType = type
        return mockSession
    }
}
