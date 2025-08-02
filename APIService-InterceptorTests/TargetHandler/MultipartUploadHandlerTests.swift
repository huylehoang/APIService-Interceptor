import XCTest
@testable import APIService_Interceptor

final class MultipartUploadHandlerTests: XCTestCase {
    var multipartUploadHandler: MultipartUploadHandler!
    var mockSessionProvider: MockSessionProvider!
    var mockProgressHandlerProvider: MockSessionProgressHandlerProvider!
    var mockDataDecoder: MockDataDecoder!
    var mockMultipartUploadTarget: MockMultipartUploadTarget!
    var mockTarget: MockTargetType!

    override func setUp() {
        super.setUp()
        mockSessionProvider = MockSessionProvider()
        mockProgressHandlerProvider = MockSessionProgressHandlerProvider()
        mockDataDecoder = MockDataDecoder()
        multipartUploadHandler = MultipartUploadHandler(
            sessionProvider: mockSessionProvider,
            progressHandlerProvider: mockProgressHandlerProvider,
            dataDecoder: mockDataDecoder
        )
        mockMultipartUploadTarget = MockMultipartUploadTarget()
        mockTarget = MockTargetType()
    }

    override func tearDown() {
        multipartUploadHandler = nil
        mockSessionProvider = nil
        mockProgressHandlerProvider = nil
        mockDataDecoder = nil
        mockMultipartUploadTarget = nil
        mockTarget = nil
        super.tearDown()
    }

    func testMultipartUploadTargetMethod() {
        XCTAssertEqual(mockMultipartUploadTarget.method, .post)
    }

    func testMultipartUploadHandlerConformance() {
        XCTAssertNotNil(multipartUploadHandler)
        XCTAssertNil(multipartUploadHandler.next)
    }

    func testMultipartUploadHandlerInitialization() {
        let handler = MultipartUploadHandler()
        XCTAssertNotNil(handler)
    }

    func testMultipartUploadHandlerWithMultipartUploadTarget() async throws {
        let testData = "test data".data(using: .utf8)!
        mockMultipartUploadTarget.multipartData = ["file": testData]
        let httpResponse = HTTPURLResponse(
            url: try mockMultipartUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
        XCTAssertNotNil(response.data)
        XCTAssertNotNil(mockMultipartUploadTarget.progressHandler)
    }

    func testMultipartUploadHandlerWithNonMultipartUploadTarget() async throws {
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
            _ = try await multipartUploadHandler.handle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, ApiError.unsupportedRequest)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testMultipartUploadHandlerWithSessionError() async throws {
        let testData = "test data".data(using: .utf8)!
        mockMultipartUploadTarget.multipartData = ["file": testData]
        mockSessionProvider.mockSession.mockUploadError = ApiError.unknown
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        do {
            _ = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, ApiError.unknown)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }
    func testMultipartUploadHandlerWithInvalidResponse() async throws {
        let testData = "test data".data(using: .utf8)!
        mockMultipartUploadTarget.multipartData = ["file": testData]
        let invalidResponse = URLResponse(
            url: try mockMultipartUploadTarget.createRequest().url!,
            mimeType: nil,
            expectedContentLength: 0,
            textEncodingName: nil
        )
        mockSessionProvider.mockSession.mockUploadResult = (testData, invalidResponse)
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        do {
            _ = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .badServerResponse)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testMultipartUploadHandlerWithDataDecoderError() async throws {
        let testData = "test data".data(using: .utf8)!
        mockMultipartUploadTarget.multipartData = ["file": testData]
        let httpResponse = HTTPURLResponse(
            url: try mockMultipartUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockError = ApiError.unknown
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        do {
            _ = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .unknown)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testMultipartUploadHandlerWithProgressHandler() async throws {
        let testData = "test data".data(using: .utf8)!
        mockMultipartUploadTarget.multipartData = ["file": testData]
        let httpResponse = HTTPURLResponse(
            url: try mockMultipartUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(mockMultipartUploadTarget.progressHandler)
        XCTAssertTrue(mockProgressHandlerProvider.progressHandlerCalled)
        XCTAssertNotNil(mockProgressHandlerProvider.mockProgressHandler.progressHandler)
    }

    func testMultipartUploadHandlerWithDifferentStatusCodes() async throws {
        let statusCodes = [200, 201, 204, 404, 500]
        let testData = "test data".data(using: .utf8)!
        mockMultipartUploadTarget.multipartData = ["file": testData]
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        for statusCode in statusCodes {
            let httpResponse = HTTPURLResponse(
                url: try mockMultipartUploadTarget.createRequest().url!,
                statusCode: statusCode,
                httpVersion: nil,
                headerFields: nil
            )!
            mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
            let response = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
            XCTAssertEqual(response.statusCode, statusCode)
        }
    }
    func testMultipartUploadHandlerWithMultipleFiles() async throws {
        let testData1 = "test data 1".data(using: .utf8)!
        let testData2 = "test data 2".data(using: .utf8)!
        mockMultipartUploadTarget.multipartData = [
            "file1": testData1,
            "file2": testData2
        ]
        let httpResponse = HTTPURLResponse(
            url: try mockMultipartUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData1, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
    }

    func testMultipartUploadHandlerWithEmptyMultipartData() async throws {
        mockMultipartUploadTarget.multipartData = [:]
        let testData = "test data".data(using: .utf8)!
        let httpResponse = HTTPURLResponse(
            url: try mockMultipartUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
    }

    func testMultipartUploadHandlerWithBackgroundSession() async throws {
        let testData = "test data".data(using: .utf8)!
        mockMultipartUploadTarget.multipartData = ["file": testData]
        let httpResponse = HTTPURLResponse(
            url: try mockMultipartUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertEqual(mockSessionProvider.sessionType, .background)
    }

    func testMultipartUploadHandlerWithCustomDataResponse() async throws {
        let testData = "test data".data(using: .utf8)!
        mockMultipartUploadTarget.multipartData = ["file": testData]
        let httpResponse = HTTPURLResponse(
            url: try mockMultipartUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
        XCTAssertNotNil(response.data)
    }

    func testMultipartUploadHandlerWithNextHandler() async throws {
        let mockNextHandler = MockTargetHandler()
        multipartUploadHandler.next = mockNextHandler
        let testData = "test data".data(using: .utf8)!
        let httpResponse = HTTPURLResponse(
            url: try mockTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDataResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        let response = try await multipartUploadHandler.handle(target: mockTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertTrue(mockNextHandler.handleCalled)
    }

    func testMultipartUploadHandlerWithNextHandlerError() async throws {
        let mockNextHandler = MockTargetHandler()
        mockNextHandler.shouldThrowError = true
        mockNextHandler.expectedError = ApiError.unsupportedRequest
        multipartUploadHandler.next = mockNextHandler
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
            _ = try await multipartUploadHandler.handle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .unsupportedRequest)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testMultipartUploadHandlerWithRequestCreationError() async throws {
        mockSessionProvider.mockSession.mockUploadError = ApiError.invalidURL
        let testData = "test data".data(using: .utf8)!
        mockMultipartUploadTarget.multipartData = ["file": testData]
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        do {
            _ = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .invalidURL)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testMultipartUploadHandlerWithBoundaryCreation() async throws {
        let testData = "test data".data(using: .utf8)!
        mockMultipartUploadTarget.multipartData = ["file": testData]
        let httpResponse = HTTPURLResponse(
            url: try mockMultipartUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
    }

    func testMultipartUploadHandlerWithMultipartBodyCreation() async throws {
        let testData = "test data".data(using: .utf8)!
        mockMultipartUploadTarget.multipartData = ["file": testData]
        let httpResponse = HTTPURLResponse(
            url: try mockMultipartUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
    }

    func testMultipartUploadHandlerWithContentTypeHeader() async throws {
        let testData = "test data".data(using: .utf8)!
        mockMultipartUploadTarget.multipartData = ["file": testData]
        let httpResponse = HTTPURLResponse(
            url: try mockMultipartUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
    }

    func testMultipartUploadHandlerWithLargeData() async throws {
        let largeData = Data(repeating: 0, count: 1024 * 1024)
        mockMultipartUploadTarget.multipartData = ["largeFile": largeData]
        let httpResponse = HTTPURLResponse(
            url: try mockMultipartUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (largeData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
    }

    func testMultipartUploadHandlerWithSpecialCharacters() async throws {
        let testData = "test data with special chars: !@#$%^&*()".data(using: .utf8)!
        mockMultipartUploadTarget.multipartData = ["specialFile": testData]
        let httpResponse = HTTPURLResponse(
            url: try mockMultipartUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
    }

    func testMultipartUploadHandlerWithNilProgressHandler() async throws {
        let testData = "test data".data(using: .utf8)!
        mockMultipartUploadTarget.multipartData = ["file": testData]
        let httpResponse = HTTPURLResponse(
            url: try mockMultipartUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (testData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = nil
        let response = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
    }

    func testMultipartUploadHandlerWithEmptyData() async throws {
        let emptyData = Data()
        mockMultipartUploadTarget.multipartData = ["emptyFile": emptyData]
        let httpResponse = HTTPURLResponse(
            url: try mockMultipartUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (emptyData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
    }

    func testMultipartUploadHandlerWithInvalidData() async throws {
        let invalidData = Data([0xFF, 0xFE, 0x00])
        mockMultipartUploadTarget.multipartData = ["invalidFile": invalidData]
        let httpResponse = HTTPURLResponse(
            url: try mockMultipartUploadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockUploadResult = (invalidData, httpResponse)
        mockDataDecoder.mockDecodedData = CustomData(id: 1, name: "test")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await multipartUploadHandler.handle(target: mockMultipartUploadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
    }
}
