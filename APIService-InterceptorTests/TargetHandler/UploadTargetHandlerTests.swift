import XCTest
@testable import APIService_Interceptor

final class UploadTargetHandlerTests: XCTestCase {
    var uploadHandler: UploadTargetHandler!
    var mockSessionProvider: MockSessionProvider!
    var mockProgressHandlerProvider: MockSessionProgressHandlerProvider!
    var mockDataDecoder: MockDataDecoder!
    var mockUploadTarget: MockUploadTarget!
    var mockTarget: MockTargetType!

    override func setUp() {
        super.setUp()
        mockSessionProvider = MockSessionProvider()
        mockProgressHandlerProvider = MockSessionProgressHandlerProvider()
        mockDataDecoder = MockDataDecoder()
        uploadHandler = UploadTargetHandler(
            sessionProvider: mockSessionProvider,
            progressHandlerProvider: mockProgressHandlerProvider,
            dataDecoder: mockDataDecoder
        )
        mockUploadTarget = MockUploadTarget()
        mockTarget = MockTargetType()
    }

    override func tearDown() {
        uploadHandler = nil
        mockSessionProvider = nil
        mockProgressHandlerProvider = nil
        mockDataDecoder = nil
        mockUploadTarget = nil
        mockTarget = nil
        super.tearDown()
    }

    func testUploadTargetMethod() {
        XCTAssertEqual(mockUploadTarget.method, .post)
    }

    func testUploadTargetHandlerConformance() {
        XCTAssertNotNil(uploadHandler)
        XCTAssertNil(uploadHandler.next)
    }

    func testUploadTargetHandlerInitialization() {
        let handler = UploadTargetHandler()
        XCTAssertNotNil(handler)
    }

    func testUploadTargetHandlerWithUploadTarget() async throws {
        let testData = "test data".data(using: .utf8)!
        mockUploadTarget.uploadData = testData
        let httpResponse = HTTPURLResponse(
            url: try mockUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await uploadHandler.handle(target: mockUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
        XCTAssertNotNil(response.data)
        XCTAssertNotNil(mockUploadTarget.progressHandler)
    }

    func testUploadTargetHandlerWithNonUploadTarget() async throws {
        let testData = "test data".data(using: .utf8)!
        let httpResponse = HTTPURLResponse(
            url: try mockTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDataResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        do {
            _ = try await uploadHandler.handle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, ApiError.unsupportedRequest)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testUploadTargetHandlerWithSessionError() async throws {
        let testData = "test data".data(using: .utf8)!
        mockUploadTarget.uploadData = testData
        mockSessionProvider.mockSession.mockUploadError = ApiError.unknown
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        do {
            _ = try await uploadHandler.handle(target: mockUploadTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, ApiError.unknown)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testUploadTargetHandlerWithInvalidResponse() async throws {
        let testData = "test data".data(using: .utf8)!
        mockUploadTarget.uploadData = testData
        let invalidResponse = URLResponse(
            url: try mockUploadTarget.createRequest().url!,
            mimeType: nil,
            expectedContentLength: 0,
            textEncodingName: nil
        )
        mockSessionProvider.mockSession.mockUploadResult = (testData, invalidResponse)
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        do {
            _ = try await uploadHandler.handle(target: mockUploadTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .badServerResponse)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testUploadTargetHandlerWithDataDecoderError() async throws {
        let testData = "test data".data(using: .utf8)!
        mockUploadTarget.uploadData = testData
        let httpResponse = HTTPURLResponse(
            url: try mockUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockError = ApiError.unknown
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        do {
            _ = try await uploadHandler.handle(target: mockUploadTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, ApiError.unknown)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testUploadTargetHandlerWithProgressHandler() async throws {
        let testData = "test data".data(using: .utf8)!
        mockUploadTarget.uploadData = testData
        let httpResponse = HTTPURLResponse(
            url: try mockUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await uploadHandler.handle(target: mockUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(mockUploadTarget.progressHandler)
        XCTAssertTrue(mockProgressHandlerProvider.progressHandlerCalled)
        XCTAssertNotNil(mockProgressHandlerProvider.mockProgressHandler.progressHandler)
    }

    func testUploadTargetHandlerWithDifferentStatusCodes() async throws {
        let statusCodes = [200, 201, 204, 404, 500]
        let testData = "test data".data(using: .utf8)!
        mockUploadTarget.uploadData = testData
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        for statusCode in statusCodes {
            let httpResponse = HTTPURLResponse(
                url: try mockUploadTarget.createRequest().url!,
                statusCode: statusCode,
                httpVersion: nil,
                headerFields: nil
            )!
            mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
            let response = try await uploadHandler.handle(target: mockUploadTarget)
            XCTAssertEqual(response.statusCode, statusCode)
        }
    }

    func testUploadTargetHandlerWithLargeData() async throws {
        let largeData = Data(repeating: 0, count: 1024 * 1024)
        mockUploadTarget.uploadData = largeData
        let httpResponse = HTTPURLResponse(
            url: try mockUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (largeData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await uploadHandler.handle(target: mockUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
    }

    func testUploadTargetHandlerWithBackgroundSession() async throws {
        let testData = "test data".data(using: .utf8)!
        mockUploadTarget.uploadData = testData
        let httpResponse = HTTPURLResponse(
            url: try mockUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await uploadHandler.handle(target: mockUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertEqual(mockSessionProvider.sessionType, .background)
    }

    func testUploadTargetHandlerWithCustomDataResponse() async throws {
        let testData = "test data".data(using: .utf8)!
        mockUploadTarget.uploadData = testData
        let httpResponse = HTTPURLResponse(
            url: try mockUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await uploadHandler.handle(target: mockUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
        XCTAssertNotNil(response.data)
    }

    func testUploadTargetHandlerWithNextHandler() async throws {
        let mockNextHandler = MockTargetHandler()
        uploadHandler.next = mockNextHandler
        let testData = "test data".data(using: .utf8)!
        let httpResponse = HTTPURLResponse(
            url: try mockTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDataResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        let response = try await uploadHandler.handle(target: mockTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertTrue(mockNextHandler.handleCalled)
    }

    func testUploadTargetHandlerWithNextHandlerError() async throws {
        let mockNextHandler = MockTargetHandler()
        mockNextHandler.shouldThrowError = true
        mockNextHandler.expectedError = ApiError.unsupportedRequest
        uploadHandler.next = mockNextHandler
        let testData = "test data".data(using: .utf8)!
        let httpResponse = HTTPURLResponse(
            url: try mockTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDataResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        do {
            _ = try await uploadHandler.handle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .unsupportedRequest)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testUploadTargetHandlerWithRequestCreationError() async throws {
        mockUploadTarget.shouldThrowRequestError = true
        mockUploadTarget.requestError = ApiError.invalidURL
        let testData = "test data".data(using: .utf8)!
        mockUploadTarget.uploadData = testData
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        do {
            _ = try await uploadHandler.handle(target: mockUploadTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .invalidURL)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testUploadTargetHandlerWithEmptyData() async throws {
        let emptyData = Data()
        mockUploadTarget.uploadData = emptyData
        let httpResponse = HTTPURLResponse(
            url: try mockUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (emptyData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await uploadHandler.handle(target: mockUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
    }

    func testUploadTargetHandlerWithSpecialCharacters() async throws {
        let testData = "test data with special chars: !@#$%^&*()".data(using: .utf8)!
        mockUploadTarget.uploadData = testData
        let httpResponse = HTTPURLResponse(
            url: try mockUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await uploadHandler.handle(target: mockUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
    }

    func testUploadTargetHandlerWithNilProgressHandler() async throws {
        let testData = "test data".data(using: .utf8)!
        mockUploadTarget.uploadData = testData
        let httpResponse = HTTPURLResponse(
            url: try mockUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = nil
        let response = try await uploadHandler.handle(target: mockUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
    }

    func testUploadTargetHandlerWithBinaryData() async throws {
        let binaryData = Data([0x00, 0x01, 0x02, 0x03, 0xFF, 0xFE, 0xFD])
        mockUploadTarget.uploadData = binaryData
        let httpResponse = HTTPURLResponse(
            url: try mockUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (binaryData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await uploadHandler.handle(target: mockUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
    }
}
