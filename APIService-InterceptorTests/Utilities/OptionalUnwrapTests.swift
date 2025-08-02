import XCTest
@testable import APIService_Interceptor

final class OptionalUnwrapTests: XCTestCase {
    func testUnwrapWithValidValue() throws {
        let optionalString: String? = "test_value"
        let result = try optionalString.unwrap(orThrow: ApiError.unknown)
        XCTAssertEqual(result, "test_value")
    }

    func testUnwrapWithIntValue() throws {
        let optionalInt: Int? = 42
        let result = try optionalInt.unwrap(orThrow: ApiError.unknown)
        XCTAssertEqual(result, 42)
    }

    func testUnwrapWithCustomData() throws {
        let customData = CustomData(id: 1, name: "test")
        let optionalData: CustomData? = customData
        let result = try optionalData.unwrap(orThrow: ApiError.unknown)
        XCTAssertEqual(result.id, customData.id)
        XCTAssertEqual(result.name, customData.name)
    }

    func testUnwrapWithNilValue() {
        let optionalString: String? = nil
        do {
            let _ = try optionalString.unwrap(orThrow: ApiError.unknown)
            XCTFail("Expected error to be thrown")
        } catch let error as ApiError {
            XCTAssertEqual(error, ApiError.unknown)
        } catch {
            XCTFail("Expected ApiError but got \(error)")
        }
    }

    func testUnwrapWithCustomError() {
        let optionalInt: Int? = nil
        do {
            let _ = try optionalInt.unwrap(orThrow: KeychainError.itemNotFound)
            XCTFail("Expected error to be thrown")
        } catch let error as KeychainError {
            XCTAssertEqual(error, KeychainError.itemNotFound)
        } catch {
            XCTFail("Expected KeychainError but got \(error)")
        }
    }

    func testUnwrapWithArray() throws {
        let array = [1, 2, 3, 4, 5]
        let optionalArray: [Int]? = array
        let result = try optionalArray.unwrap(orThrow: ApiError.unknown)
        XCTAssertEqual(result, array)
    }

    func testUnwrapWithDictionary() throws {
        let dict = ["key1": "value1", "key2": "value2"]
        let optionalDict: [String: String]? = dict
        let result = try optionalDict.unwrap(orThrow: ApiError.unknown)
        XCTAssertEqual(result, dict)
    }

    func testUnwrapWithEmptyString() throws {
        let emptyString = ""
        let optionalString: String? = emptyString
        let result = try optionalString.unwrap(orThrow: ApiError.unknown)
        XCTAssertEqual(result, emptyString)
    }

    func testUnwrapWithZeroValue() throws {
        let zeroValue = 0
        let optionalInt: Int? = zeroValue
        let result = try optionalInt.unwrap(orThrow: ApiError.unknown)
        XCTAssertEqual(result, zeroValue)
    }

    func testUnwrapWithBooleanValue() throws {
        let trueValue = true
        let optionalBool: Bool? = trueValue
        let result = try optionalBool.unwrap(orThrow: ApiError.unknown)
        XCTAssertEqual(result, trueValue)
    }

    func testUnwrapWithDoubleValue() throws {
        let doubleValue = 3.14159
        let optionalDouble: Double? = doubleValue
        let result = try optionalDouble.unwrap(orThrow: ApiError.unknown)
        XCTAssertEqual(result, doubleValue)
    }
}
