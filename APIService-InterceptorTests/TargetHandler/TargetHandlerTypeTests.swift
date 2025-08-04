import XCTest
@testable import APIService_Interceptor

final class TargetHandlerTypeTests: XCTestCase {
    var mockHandler: MockTargetHandler!
    var mockNextHandler: MockTargetHandler!
    var mockTarget: MockTargetType!

    override func setUp() {
        super.setUp()
        mockHandler = MockTargetHandler()
        mockNextHandler = MockTargetHandler()
        mockTarget = MockTargetType()
    }

    override func tearDown() {
        mockHandler = nil
        mockNextHandler = nil
        mockTarget = nil
        super.tearDown()
    }

    func testTargetHandlerTypeDefaultNext() {
        let defaultMockHandler = MockDefaultTargetHandler()
        XCTAssertNil(defaultMockHandler.next)
    }

    func testTargetHandlerTypeNext() {
        mockHandler.setNext(mockNextHandler)
        XCTAssertNotNil(mockHandler.next)
    }

    func testTargetHandlerTypeNextHandleWithNext() async throws {
        mockHandler.setNext(mockNextHandler)
        mockNextHandler.shouldThrowError = false
        mockNextHandler.expectedResponse = TargetResponse<String>(statusCode: 200)
        let response = try await mockHandler.nextHandle(target: mockTarget)
        XCTAssertEqual(response.statusCode, 200)
    }

    func testTargetHandlerTypeNextHandleWithoutNext() async throws {
        do {
            _ = try await mockHandler.nextHandle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .unsupportedRequest)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testTargetHandlerTypeNextHandleWithNextThrowing() async throws {
        mockHandler.setNext(mockNextHandler)
        mockNextHandler.shouldThrowError = true
        mockNextHandler.expectedError = ApiError.invalidURL
        do {
            _ = try await mockHandler.nextHandle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .invalidURL)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testTargetHandlerTypeNextHandleWithCustomError() async throws {
        mockHandler.setNext(mockNextHandler)
        mockNextHandler.shouldThrowError = true
        mockNextHandler.expectedError = ApiError.requiredAccessToken
        do {
            _ = try await mockHandler.nextHandle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .requiredAccessToken)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testTargetHandlerTypeNextHandleWithComplexResponse() async throws {
        let testData = "test data".data(using: .utf8)!
        let complexResponse = TargetResponse<String>(
            response: "test response",
            data: testData,
            statusCode: 201
        )
        mockHandler.setNext(mockNextHandler)
        mockNextHandler.shouldThrowError = false
        mockNextHandler.expectedResponse = complexResponse
        let response = try await mockHandler.nextHandle(target: mockTarget)
        XCTAssertEqual(response.response, "test response")
        XCTAssertEqual(response.data, testData)
        XCTAssertEqual(response.statusCode, 201)
    }

    func testTargetHandlerTypeNextHandleWithNilResponse() async throws {
        mockHandler.setNext(mockNextHandler)
        mockNextHandler.shouldThrowError = false
        mockNextHandler.expectedResponse = TargetResponse<String>(statusCode: 404)
        let response = try await mockHandler.nextHandle(target: mockTarget)
        XCTAssertNil(response.response)
        XCTAssertNil(response.data)
        XCTAssertEqual(response.statusCode, 404)
    }

    func testTargetHandlerTypeNextHandleWithMultipleHandlers() async throws {
        let thirdHandler = MockTargetHandler()
        mockHandler.setNext(mockNextHandler).setNext(thirdHandler)
        thirdHandler.shouldThrowError = false
        thirdHandler.expectedResponse = TargetResponse<String>(statusCode: 200)
        let response = try await mockHandler.nextHandle(target: mockTarget)
        XCTAssertEqual(response.statusCode, 200)
    }

    func testTargetHandlerTypeNextHandleWithDifferentTargetTypes() async throws {
        let mockEmptyDataTarget = MockEmptyDataTarget()
        mockHandler.setNext(mockNextHandler)
        mockNextHandler.shouldThrowError = false
        mockNextHandler.expectedEmptyDataResponse = TargetResponse<EmptyData>(statusCode: 200)
        let response = try await mockHandler.nextHandle(target: mockEmptyDataTarget)
        XCTAssertEqual(response.statusCode, 200)
    }

    func testTargetHandlerTypeNextHandleWithCustomTarget() async throws {
        let customTarget = MockCustomTarget()
        mockHandler.setNext(mockNextHandler)
        mockNextHandler.shouldThrowError = false
        mockNextHandler.expectedCustomResponse = TargetResponse<CustomData>(statusCode: 200)
        let response = try await mockHandler.nextHandle(target: customTarget)
        XCTAssertEqual(response.statusCode, 200)
    }

    func testTargetHandlerTypeNextHandleWithErrorInChain() async throws {
        let thirdHandler = MockTargetHandler()
        mockHandler.setNext(mockNextHandler).setNext(thirdHandler)
        mockNextHandler.shouldThrowError = true
        mockNextHandler.expectedError = ApiError.badServerResponse
        do {
            _ = try await mockHandler.nextHandle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .badServerResponse)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testTargetHandlerTypeNextHandleWithAsyncError() async throws {
        mockHandler.setNext(mockNextHandler)
        mockNextHandler.shouldThrowError = true
        mockNextHandler.expectedError = ApiError.unknown
        do {
            _ = try await mockHandler.nextHandle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .unknown)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testTargetHandlerTypeNextHandleWithMessageError() async throws {
        mockHandler.setNext(mockNextHandler)
        mockNextHandler.shouldThrowError = true
        mockNextHandler.expectedError = ApiError.message("Custom error message")
        do {
            _ = try await mockHandler.nextHandle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            if case .message(let message) = error {
                XCTAssertEqual(message, "Custom error message")
            } else {
                XCTFail("Expected message error")
            }
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testTargetHandlerTypeNextHandleWithErrorError() async throws {
        let customError = NSError(domain: "TestDomain", code: 123, userInfo: nil)
        mockHandler.setNext(mockNextHandler)
        mockNextHandler.shouldThrowError = true
        mockNextHandler.expectedError = ApiError.error(customError)
        do {
            _ = try await mockHandler.nextHandle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            if case .error(let wrappedError) = error {
                XCTAssertEqual(wrappedError.localizedDescription, customError.localizedDescription)
            } else {
                XCTFail("Expected error case")
            }
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    //    func testTargetHandlerTypeNextHandleWithConcurrentAccess() async throws {
    //        mockHandler.setNext(mockNextHandler)
    //        mockNextHandler.shouldThrowError = false
    //        mockNextHandler.expectedResponse = TargetResponse<String>(statusCode: 200)
    //        let group = DispatchGroup()
    //        var responses: [TargetResponse<String>] = []
    //        for _ in 0..<5 {
    //            group.enter()
    //            Task {
    //                let response = try await mockHandler.nextHandle(target: mockTarget)
    //                responses.append(response)
    //                group.leave()
    //            }
    //        }
    //        group.wait()
    //        XCTAssertEqual(responses.count, 5)
    //        for response in responses {
    //            XCTAssertEqual(response.statusCode, 200)
    //        }
    //    }

    func testTargetHandlerTypeNextHandleWithTimeout() async throws {
        mockHandler.setNext(mockNextHandler)
        mockNextHandler.shouldThrowError = true
        mockNextHandler.expectedError = ApiError.networkRetryTimeout
        let startTime = Date()
        do {
            _ = try await mockHandler.nextHandle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .networkRetryTimeout)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
        let endTime = Date()
        XCTAssertLessThan(endTime.timeIntervalSince(startTime), 1.0)
    }

    func testTargetHandlerTypeNextHandleWithLargeResponse() async throws {
        let largeData = String(repeating: "test", count: 1000).data(using: .utf8)!
        let largeResponse = TargetResponse<String>(
            response: String(repeating: "response", count: 100),
            data: largeData,
            statusCode: 200
        )
        mockHandler.setNext(mockNextHandler)
        mockNextHandler.shouldThrowError = false
        mockNextHandler.expectedResponse = largeResponse
        let response = try await mockHandler.nextHandle(target: mockTarget)
        XCTAssertEqual(response.response, String(repeating: "response", count: 100))
        XCTAssertEqual(response.data, largeData)
        XCTAssertEqual(response.statusCode, 200)
    }

    func testTargetHandlerTypeNextHandleWithNilNext() async throws {
        mockHandler.next = nil
        do {
            _ = try await mockHandler.nextHandle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .unsupportedRequest)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testTargetHandlerTypeNextHandleWithCircularReference() async throws {
        mockHandler.setNext(mockNextHandler)
        mockNextHandler.setNext(mockHandler)
        mockNextHandler.shouldThrowError = true
        mockNextHandler.expectedError = ApiError.unsupportedRequest
        do {
            _ = try await mockHandler.nextHandle(target: mockTarget)
            XCTFail("Expected error but got success")
        } catch let error as ApiError {
            XCTAssertEqual(error, .unsupportedRequest)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }
}

struct CustomData: Codable, Equatable {
    let id: Int
    let name: String
}

struct MockCustomTarget: TargetType {
    typealias DataType = CustomData
    var scheme: String = "https"
    var host: String = "api.example.com"
    var path: String = "/custom"
    var method: HTTPMethod = .get
    var parameters: [String: Any]?
    var body: HTTPBody?
    var headers: [String: String]?
}
