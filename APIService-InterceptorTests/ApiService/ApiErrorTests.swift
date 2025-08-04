import XCTest
@testable import APIService_Interceptor

final class ApiErrorTests: XCTestCase {
    func testRequestIsCancelled() {
        let error = ApiError.requestIsCancelled
        XCTAssertEqual(error.errorDescription, "Request Is Cancelled")
        XCTAssertEqual(error, ApiError.requestIsCancelled)
        XCTAssertNotEqual(error, ApiError.invalidURL)
    }

    func testInvalidURL() {
        let error = ApiError.invalidURL
        XCTAssertEqual(error.errorDescription, "Invalid URL")
        XCTAssertEqual(error, ApiError.invalidURL)
        XCTAssertNotEqual(error, ApiError.requestIsCancelled)
    }

    func testRequiredAccessToken() {
        let error = ApiError.requiredAccessToken
        XCTAssertEqual(error.errorDescription, "Access Token Is Required")
        XCTAssertEqual(error, ApiError.requiredAccessToken)
        XCTAssertNotEqual(error, ApiError.invalidURL)
    }

    func testRequiredEncryptingData() {
        let error = ApiError.requiredEncryptingData
        XCTAssertEqual(error.errorDescription, "Encrypting Data Is Required")
        XCTAssertEqual(error, ApiError.requiredEncryptingData)
        XCTAssertNotEqual(error, ApiError.requiredAccessToken)
    }

    func testRequiredDecryptingData() {
        let error = ApiError.requiredDecryptingData
        XCTAssertEqual(error.errorDescription, "Decrypting Data Is Required")
        XCTAssertEqual(error, ApiError.requiredDecryptingData)
        XCTAssertNotEqual(error, ApiError.requiredEncryptingData)
    }

    func testNetworkRetryTimeout() {
        let error = ApiError.networkRetryTimeout
        XCTAssertEqual(error.errorDescription, "Network Retrying Timeout")
        XCTAssertEqual(error, ApiError.networkRetryTimeout)
        XCTAssertNotEqual(error, ApiError.requiredDecryptingData)
    }

    func testMissingApiKey() {
        let error = ApiError.missingApiKey
        XCTAssertEqual(error.errorDescription, "Missing API Key")
        XCTAssertEqual(error, ApiError.missingApiKey)
        XCTAssertNotEqual(error, ApiError.networkRetryTimeout)
    }

    func testUnsupportedRequest() {
        let error = ApiError.unsupportedRequest
        XCTAssertEqual(error.errorDescription, "Unsupported Request")
        XCTAssertEqual(error, ApiError.unsupportedRequest)
        XCTAssertNotEqual(error, ApiError.missingApiKey)
    }

    func testUnableToCreateMultipartData() {
        let error = ApiError.unableToCreateMultipartData
        XCTAssertEqual(error.errorDescription, "Unable To Create Multipart Data")
        XCTAssertEqual(error, ApiError.unableToCreateMultipartData)
        XCTAssertNotEqual(error, ApiError.unsupportedRequest)
    }

    func testBadServerResponse() {
        let error = ApiError.badServerResponse
        XCTAssertEqual(error.errorDescription, "Bad Server Response")
        XCTAssertEqual(error, ApiError.badServerResponse)
        XCTAssertNotEqual(error, ApiError.unableToCreateMultipartData)
    }

    func testNoDataFound() {
        let error = ApiError.noDataFound
        XCTAssertEqual(error.errorDescription, "No Data Found")
        XCTAssertEqual(error, ApiError.noDataFound)
        XCTAssertNotEqual(error, ApiError.badServerResponse)
    }

    func testUnknown() {
        let error = ApiError.unknown
        XCTAssertEqual(error.errorDescription, "Something Went Wrong!!!")
        XCTAssertEqual(error, ApiError.unknown)
        XCTAssertNotEqual(error, ApiError.noDataFound)
    }

    func testMessage() {
        let customMessage = "Custom error message"
        let error = ApiError.message(customMessage)
        XCTAssertEqual(error.errorDescription, customMessage)
        XCTAssertEqual(error, ApiError.message(customMessage))
        XCTAssertNotEqual(error, ApiError.message("Different message"))
        XCTAssertNotEqual(error, ApiError.unknown)
    }

    func testError() {
        let underlyingError = NSError(
            domain: "test",
            code: 1,
            userInfo: [NSLocalizedDescriptionKey: "Test error"]
        )
        let error = ApiError.error(underlyingError)
        XCTAssertEqual(error.errorDescription, underlyingError.localizedDescription)
        XCTAssertEqual(error, ApiError.error(underlyingError))
        let differentError = NSError(
            domain: "test",
            code: 2,
            userInfo: [NSLocalizedDescriptionKey: "Different error"]
        )
        XCTAssertNotEqual(error, ApiError.error(differentError))
        XCTAssertNotEqual(error, ApiError.unknown)
    }
} 
