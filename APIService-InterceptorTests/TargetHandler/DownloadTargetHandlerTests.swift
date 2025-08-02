import XCTest
@testable import APIService_Interceptor

final class DownloadTargetHandlerTests: XCTestCase {
    var downloadHandler: DownloadTargetHandler!
    var mockSessionProvider: MockSessionProvider!
    var mockProgressHandlerProvider: MockSessionProgressHandlerProvider!
    var mockFileManager: MockFileManager!
    var mockDownloadTarget: MockDownloadTarget!
    var mockNextHandler: MockTargetHandler!

    override func setUp() {
        super.setUp()
        mockSessionProvider = MockSessionProvider()
        mockProgressHandlerProvider = MockSessionProgressHandlerProvider()
        mockFileManager = MockFileManager()
        mockDownloadTarget = MockDownloadTarget()
        mockNextHandler = MockTargetHandler()
        downloadHandler = DownloadTargetHandler(
            sessionProvider: mockSessionProvider,
            progressHandlerProvider: mockProgressHandlerProvider,
            fileManager: mockFileManager
        )
        downloadHandler.setNext(mockNextHandler)
    }

    override func tearDown() {
        downloadHandler = nil
        mockSessionProvider = nil
        mockProgressHandlerProvider = nil
        mockFileManager = nil
        mockDownloadTarget = nil
        mockNextHandler = nil
        super.tearDown()
    }

    func testMultipartUploadTargetMethod() {
        XCTAssertEqual(mockDownloadTarget.method, .get)
    }

    func testDownloadTargetHandlerInitialization() {
        XCTAssertNotNil(downloadHandler)
        XCTAssertNotNil(downloadHandler.next)
    }

    func testDownloadTargetHandlerWithDownloadTarget() async throws {
        let tempURL = URL(fileURLWithPath: "/temp/file.tmp")
        let httpResponse = HTTPURLResponse(
            url: try mockDownloadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDownloadResult = (tempURL, httpResponse)
        mockFileManager.fileExistsResult = false
        mockFileManager.moveItemShouldThrow = false
        mockFileManager.removeItemShouldThrow = false
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await downloadHandler.handle(target: mockDownloadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
        XCTAssertNotNil(mockDownloadTarget.progressHandler)
    }

    func testDownloadTargetHandlerWithExistingFile() async throws {
        let tempURL = URL(fileURLWithPath: "/temp/file.tmp")
        let httpResponse = HTTPURLResponse(
            url: try mockDownloadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDownloadResult = (tempURL, httpResponse)
        mockFileManager.fileExistsResult = true
        mockFileManager.moveItemShouldThrow = false
        mockFileManager.removeItemShouldThrow = false
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await downloadHandler.handle(target: mockDownloadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertTrue(mockFileManager.removeItemCalled)
    }

    func testDownloadTargetHandlerWithNonDownloadTarget() async throws {
        let regularTarget = MockTargetType()
        mockNextHandler.shouldThrowError = false
        mockNextHandler.expectedResponse = TargetResponse<String>(statusCode: 200)
        let response = try await downloadHandler.handle(target: regularTarget)
        XCTAssertEqual(response.statusCode, 200)
    }

    func testDownloadTargetHandlerWithSessionError() async throws {
        mockSessionProvider.mockSession.mockDownloadError = ApiError.networkRetryTimeout
        do {
            _ = try await downloadHandler.handle(target: mockDownloadTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .networkRetryTimeout)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testDownloadTargetHandlerWithInvalidResponse() async throws {
        let tempURL = URL(fileURLWithPath: "/temp/file.tmp")
        let invalidResponse = URLResponse(
            url: try mockDownloadTarget.createRequest().url!,
            mimeType: nil,
            expectedContentLength: 0,
            textEncodingName: nil
        )
        mockSessionProvider.mockSession.mockDownloadResult = (tempURL, invalidResponse)
        do {
            _ = try await downloadHandler.handle(target: mockDownloadTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .badServerResponse)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testDownloadTargetHandlerWithFileManagerError() async throws {
        let tempURL = URL(fileURLWithPath: "/temp/file.tmp")
        let httpResponse = HTTPURLResponse(
            url: try mockDownloadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDownloadResult = (tempURL, httpResponse)
        mockFileManager.fileExistsResult = false
        mockFileManager.moveItemShouldThrow = true
        mockFileManager.moveItemError = ApiError.unknown
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        do {
            _ = try await downloadHandler.handle(target: mockDownloadTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .unknown)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testDownloadTargetHandlerWithRemoveItemError() async throws {
        let tempURL = URL(fileURLWithPath: "/temp/file.tmp")
        let httpResponse = HTTPURLResponse(
            url: try mockDownloadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDownloadResult = (tempURL, httpResponse)
        mockFileManager.fileExistsResult = true
        mockFileManager.removeItemShouldThrow = true
        mockFileManager.removeItemError = ApiError.unknown
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        do {
            _ = try await downloadHandler.handle(target: mockDownloadTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .unknown)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testDownloadTargetHandlerWithTempFileRemoveError() async throws {
        let tempURL = URL(fileURLWithPath: "/temp/file.tmp")
        let httpResponse = HTTPURLResponse(
            url: try mockDownloadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDownloadResult = (tempURL, httpResponse)
        mockFileManager.fileExistsResult = false
        mockFileManager.moveItemShouldThrow = false
        mockFileManager.removeItemShouldThrow = true
        mockFileManager.removeItemError = ApiError.unknown
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        do {
            _ = try await downloadHandler.handle(target: mockDownloadTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .unknown)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testDownloadTargetHandlerWithProgressHandler() async throws {
        let tempURL = URL(fileURLWithPath: "/temp/file.tmp")
        let httpResponse = HTTPURLResponse(
            url: try mockDownloadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDownloadResult = (tempURL, httpResponse)
        mockFileManager.fileExistsResult = false
        mockFileManager.moveItemShouldThrow = false
        mockFileManager.removeItemShouldThrow = false
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await downloadHandler.handle(target: mockDownloadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(mockDownloadTarget.progressHandler)
        XCTAssertTrue(mockProgressHandlerProvider.progressHandlerCalled)
        XCTAssertNotNil(mockProgressHandlerProvider.mockProgressHandler.progressHandler)
    }

    func testDownloadTargetHandlerWithDifferentStatusCodes() async throws {
        let statusCodes = [200, 201, 204, 404, 500]
        let tempURL = URL(fileURLWithPath: "/temp/file.tmp")
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        for statusCode in statusCodes {
            let httpResponse = HTTPURLResponse(
                url: try mockDownloadTarget.createRequest().url!,
                statusCode: statusCode,
                httpVersion: nil,
                headerFields: nil
            )!
            mockSessionProvider.mockSession.mockDownloadResult = (tempURL, httpResponse)
            mockFileManager.fileExistsResult = false
            mockFileManager.moveItemShouldThrow = false
            mockFileManager.removeItemShouldThrow = false
            let response = try await downloadHandler.handle(target: mockDownloadTarget)
            XCTAssertEqual(response.statusCode, statusCode)
        }
    }

    func testDownloadTargetHandlerWithCustomDestinationURL() async throws {
        let customURL = URL(fileURLWithPath: "/custom/path/file.pdf")
        mockDownloadTarget.destinationURL = customURL
        let tempURL = URL(fileURLWithPath: "/temp/file.tmp")
        let httpResponse = HTTPURLResponse(
            url: try mockDownloadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDownloadResult = (tempURL, httpResponse)
        mockFileManager.fileExistsResult = false
        mockFileManager.moveItemShouldThrow = false
        mockFileManager.removeItemShouldThrow = false
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await downloadHandler.handle(target: mockDownloadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertEqual(mockFileManager.moveItemDstURL, customURL)
    }

    func testDownloadTargetHandlerWithNextHandlerError() async throws {
        let regularTarget = MockTargetType()
        mockNextHandler.shouldThrowError = true
        mockNextHandler.expectedError = ApiError.networkRetryTimeout
        do {
            _ = try await downloadHandler.handle(target: regularTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .networkRetryTimeout)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testDownloadTargetHandlerWithRequestCreationError() async throws {
        mockSessionProvider.mockSession.mockDownloadError = ApiError.invalidURL
        do {
            _ = try await downloadHandler.handle(target: mockDownloadTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .invalidURL)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testDownloadTargetHandlerWithBackgroundSession() async throws {
        let tempURL = URL(fileURLWithPath: "/temp/file.tmp")
        let httpResponse = HTTPURLResponse(
            url: try mockDownloadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDownloadResult = (tempURL, httpResponse)
        mockFileManager.fileExistsResult = false
        mockFileManager.moveItemShouldThrow = false
        mockFileManager.removeItemShouldThrow = false
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await downloadHandler.handle(target: mockDownloadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertEqual(mockSessionProvider.sessionType, .background)
    }

    func testDownloadTargetHandlerWithEmptyDataResponse() async throws {
        let tempURL = URL(fileURLWithPath: "/temp/file.tmp")
        let httpResponse = HTTPURLResponse(
            url: try mockDownloadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDownloadResult = (tempURL, httpResponse)
        mockFileManager.fileExistsResult = false
        mockFileManager.moveItemShouldThrow = false
        mockFileManager.removeItemShouldThrow = false
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await downloadHandler.handle(target: mockDownloadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertNotNil(response.response)
    }

    func testDownloadTargetHandlerWithFileManagerOperations() async throws {
        let tempURL = URL(fileURLWithPath: "/temp/file.tmp")
        let httpResponse = HTTPURLResponse(
            url: try mockDownloadTarget.createRequest().url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        mockSessionProvider.mockSession.mockDownloadResult = (tempURL, httpResponse)
        mockFileManager.fileExistsResult = false
        mockFileManager.moveItemShouldThrow = false
        mockFileManager.removeItemShouldThrow = false
        mockProgressHandlerProvider.mockProgressHandler.progressHandler = { _ in }
        let response = try await downloadHandler.handle(target: mockDownloadTarget)
        XCTAssertEqual(response.statusCode, 200)
        XCTAssertTrue(mockFileManager.fileExistsCalled)
        XCTAssertTrue(mockFileManager.moveItemCalled)
        XCTAssertTrue(mockFileManager.removeItemCalled)
        XCTAssertEqual(mockFileManager.moveItemSrcURL, tempURL)
        XCTAssertEqual(mockFileManager.moveItemDstURL, mockDownloadTarget.destinationURL)
        XCTAssertEqual(mockFileManager.removeItemURL, tempURL)
    }
}
