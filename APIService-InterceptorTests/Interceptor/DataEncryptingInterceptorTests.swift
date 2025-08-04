import XCTest
@testable import APIService_Interceptor

final class DataEncryptingInterceptorTests: XCTestCase {

    private var mockEncryptor: MockEncryptor!
    private var mockDataDecoder: MockStringDataDecoder!
    private var interceptor: DataEncryptingInterceptor!

    override func setUp() {
        super.setUp()
        mockEncryptor = MockEncryptor()
        mockDataDecoder = MockStringDataDecoder()
        interceptor = DataEncryptingInterceptor(
            encryptor: mockEncryptor,
            dataDecoder: mockDataDecoder
        )
    }

    override func tearDown() {
        mockEncryptor = nil
        mockDataDecoder = nil
        interceptor = nil
        super.tearDown()
    }

    func testInterceptTarget_NotDataEncryptingRequiredType_ReturnsOriginalTarget() async throws {
        var target = MockTargetType()
        target.body = .parameters(["test": "data"])
        let result = try await interceptor.intercept(target: target)
        XCTAssertEqual(result.body?.data, target.body?.data)
        XCTAssertFalse(mockEncryptor.encryptCalled)
    }

    func testInterceptTarget_DataEncryptingRequiredType_WithoutBody_ThrowsError() async {
        var target = MockEncryptedTargetType()
        target.body = nil
        do {
            _ = try await interceptor.intercept(target: target)
            XCTFail("Expected error")
        } catch {
            XCTAssertEqual(
                error.localizedDescription,
                ApiError.requiredEncryptingData.localizedDescription
            )
        }
        XCTAssertFalse(mockEncryptor.encryptCalled)
    }

    func testInterceptTarget_DataEncryptingRequiredType_WithBody_EncryptsAndReturnsModifiedTarget()
    async throws {
        var target = MockEncryptedTargetType()
        target.body = .parameters(["test": "data"])
        let encryptedData = "encrypted".data(using: .utf8)!
        mockEncryptor.mockEncryptedData = encryptedData
        let result = try await interceptor.intercept(target: target)
        XCTAssertEqual(result.body?.data, encryptedData)
        XCTAssertTrue(mockEncryptor.encryptCalled)
    }

    func testInterceptTarget_DataEncryptingRequiredType_EncryptionFails_ThrowsError() async {
        var target = MockEncryptedTargetType()
        target.body = .parameters(["test": "data"])
        mockEncryptor.mockError = AES256EncryptorError.encryptionFailed
        do {
            _ = try await interceptor.intercept(target: target)
            XCTFail("Expected error")
        } catch {
            XCTAssertEqual(
                error.localizedDescription,
                AES256EncryptorError.encryptionFailed.localizedDescription
            )
        }
        XCTAssertTrue(mockEncryptor.encryptCalled)
    }

    func testInterceptResponse_NotDataDecryptingRequiredType_ReturnsOriginalResponse()
    async throws {
        let target = MockTargetType()
        let response = TargetResponse<String>(
            response: "test response",
            data: "test data".data(using: .utf8),
            statusCode: 200
        )
        let result = try await interceptor.intercept(response: response, target: target)
        XCTAssertEqual(result.response, response.response)
        XCTAssertEqual(result.data, response.data)
        XCTAssertEqual(result.statusCode, response.statusCode)
        XCTAssertFalse(mockEncryptor.decryptCalled)
        XCTAssertFalse(mockDataDecoder.decodeCalled)
    }

    func testInterceptResponse_DataDecryptingRequiredType_WithoutData_ThrowsError() async {
        let target = MockDecryptedTargetType()
        let response = TargetResponse<String>(
            response: nil,
            data: nil,
            statusCode: 404
        )
        do {
            _ = try await interceptor.intercept(response: response, target: target)
            XCTFail("Expected error")
        } catch {
            XCTAssertEqual(
                error.localizedDescription,
                ApiError.requiredDecryptingData.localizedDescription
            )
        }
        XCTAssertFalse(mockEncryptor.decryptCalled)
        XCTAssertFalse(mockDataDecoder.decodeCalled)
    }

    func testInterceptResponse_DataDecryptingRequiredType_DecryptionFails_ThrowsError() async {
        let target = MockDecryptedTargetType()
        let encryptedData = "encrypted".data(using: .utf8)!
        let response = TargetResponse<String>(
            response: nil,
            data: encryptedData,
            statusCode: 200
        )
        mockEncryptor.mockError = AES256EncryptorError.decryptionFailed
        do {
            _ = try await interceptor.intercept(response: response, target: target)
            XCTFail("Expected error")
        } catch {
            XCTAssertEqual(
                error.localizedDescription,
                AES256EncryptorError.decryptionFailed.localizedDescription
            )
        }
        XCTAssertTrue(mockEncryptor.decryptCalled)
        XCTAssertFalse(mockDataDecoder.decodeCalled)
    }

    func testInterceptResponse_DataDecryptingRequiredType_DecodingFails_ThrowsError() async {
        let target = MockDecryptedTargetType()
        let encryptedData = "encrypted".data(using: .utf8)!
        let decryptedData = "decrypted".data(using: .utf8)!
        let response = TargetResponse<String>(
            response: nil,
            data: encryptedData,
            statusCode: 200
        )
        mockEncryptor.mockDecryptedData = decryptedData
        mockDataDecoder.mockError = ApiError.unknown
        do {
            _ = try await interceptor.intercept(response: response, target: target)
            XCTFail("Expected error")
        } catch {
            XCTAssertEqual(error.localizedDescription, ApiError.unknown.localizedDescription)
        }
        XCTAssertTrue(mockEncryptor.decryptCalled)
        XCTAssertTrue(mockDataDecoder.decodeCalled)
    }

    func testIntegration_WithMockStringTargetRequester() async throws {
        let mockRequester = MockStringTargetRequester()
        let encryptedData = "encrypted".data(using: .utf8)!
        let decryptedData = "decrypted".data(using: .utf8)!
        let decodedResponse = "decoded response"
        mockRequester.mockResponse = TargetResponse<String>(
            response: nil,
            data: encryptedData,
            statusCode: 200
        )
        mockEncryptor.mockDecryptedData = decryptedData
        mockDataDecoder.mockDecodedString = decodedResponse
        var target = MockDecryptedTargetType()
        target.body = .parameters(["test": "data"])
        let response = mockRequester.mockResponse!
        let decryptedResponse = try await interceptor.intercept(response: response, target: target)
        XCTAssertEqual(decryptedResponse.response, decodedResponse)
        XCTAssertEqual(decryptedResponse.data, decryptedData)
        XCTAssertEqual(decryptedResponse.statusCode, response.statusCode)
        XCTAssertTrue(mockEncryptor.decryptCalled)
        XCTAssertTrue(mockDataDecoder.decodeCalled)
    }
}

// MARK: - Mock Objects

private class MockEncryptor: EncryptorType {
    var encryptCalled = false
    var decryptCalled = false
    var encryptedData: Data?
    var decryptedData: Data?
    var mockEncryptedData: Data?
    var mockDecryptedData: Data?
    var mockError: Error?

    func encrypt(_ data: Data) throws -> Data {
        encryptCalled = true
        encryptedData = data
        if let mockError = mockError {
            throw mockError
        }
        return mockEncryptedData ?? data
    }

    func decrypt(_ data: Data) throws -> Data {
        decryptCalled = true
        decryptedData = data
        if let mockError = mockError {
            throw mockError
        }
        return mockDecryptedData ?? data
    }
}

private class MockStringDataDecoder: DataDecoderType {
    var decodeCalled = false
    var mockDecodedString: String?
    var mockError: Error?

    func decode<T>(data: Data) throws -> T? where T: Decodable {
        decodeCalled = true
        if let mockError = mockError {
            throw mockError
        }
        if T.self == String.self, let mockDecodedString = mockDecodedString {
            return mockDecodedString as? T
        }
        if T.self == EmptyData.self {
            return EmptyData() as? T
        }
        return nil
    }
}

struct MockEncryptedTargetType: TargetType, DataEncryptingRequiredType {
    typealias DataType = String
    var scheme: String = "https"
    var host: String = "api.example.com"
    var path: String = "/test"
    var method: HTTPMethod = .post
    var parameters: [String: Any]?
    var body: HTTPBody?
    var headers: [String: String]?
}

struct MockDecryptedTargetType: TargetType, DataDecryptingRequiredType {
    typealias DataType = String
    var scheme: String = "https"
    var host: String = "api.example.com"
    var path: String = "/test"
    var method: HTTPMethod = .get
    var parameters: [String: Any]?
    var body: HTTPBody?
    var headers: [String: String]?
}
