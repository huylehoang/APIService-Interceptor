import XCTest
@testable import APIService_Interceptor

final class DataDecoderTests: XCTestCase {
    var dataDecoder: DataDecoder!

    override func setUp() {
        super.setUp()
        dataDecoder = DataDecoder()
    }

    override func tearDown() {
        dataDecoder = nil
        super.tearDown()
    }

    func testDataDecoderWithValidCustomData() throws {
        let customData = CustomData(id: 1, name: "test")
        let jsonData = try JSONSerialization.data(withJSONObject: ["id": 1, "name": "test"])
        let result: CustomData? = try dataDecoder.decode(data: jsonData)
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.id, customData.id)
        XCTAssertEqual(result?.name, customData.name)
    }

    func testDataDecoderWithValidEmptyData() throws {
        let jsonData = try JSONSerialization.data(withJSONObject: [:])
        let result: EmptyData? = try dataDecoder.decode(data: jsonData)
        XCTAssertNotNil(result)
    }

    func testDataDecoderWithInvalidJSON() throws {
        let invalidData = "invalid json".data(using: .utf8)!
        let result: CustomData? = try dataDecoder.decode(data: invalidData)
        XCTAssertNil(result)
    }

    func testDataDecoderWithApiErrorResponse() {
        let errorResponse = ["data": ["error": [["msg": "Test error message"]]]]
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: errorResponse)
            let _: CustomData? = try dataDecoder.decode(data: jsonData)
            XCTFail("Expected error to be thrown")
        } catch {
            XCTAssertEqual(error as? ApiError, ApiError.message("Test error message"))
        }
    }

    func testDataDecoderWithMultipleErrorMessages() {
        let errorResponse = ["data": ["error": [["msg": "First error"], ["msg": "Second error"]]]]
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: errorResponse)
            let _: CustomData? = try dataDecoder.decode(data: jsonData)
            XCTFail("Expected error to be thrown")
        } catch {
            XCTAssertEqual(error as? ApiError, ApiError.message("First error"))
        }
    }

    func testDataDecoderWithEmptyErrorArray() {
        let errorResponse = ["data": ["error": []]]
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: errorResponse)
            let result: CustomData? = try dataDecoder.decode(data: jsonData)
            XCTAssertNil(result)
        } catch {
            XCTFail("Expected no error to be thrown")
        }
    }

    func testDataDecoderWithSnakeCaseKeys() throws {
        let customData = CustomData(id: 2, name: "snake_case_test")
        let jsonData = try JSONSerialization.data(
            withJSONObject: ["id": 2, "name": "snake_case_test"]
        )
        let result: CustomData? = try dataDecoder.decode(data: jsonData)
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.id, customData.id)
        XCTAssertEqual(result?.name, customData.name)
    }

    func testDataDecoderWithISO8601Date() throws {
        struct DateTestData: Decodable {
            let id: Int
            let date: Date
        }

        let dateString = "2023-01-01T12:00:00Z"
        let jsonData = try JSONSerialization.data(withJSONObject: ["id": 1, "date": dateString])
        let result: DateTestData? = try dataDecoder.decode(data: jsonData)
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.id, 1)
    }

    func testDataDecoderWithEmptyData() throws {
        let emptyData = Data()
        let result: CustomData? = try dataDecoder.decode(data: emptyData)
        XCTAssertNil(result)
    }

    func testDataDecoderWithNilData() throws {
        let result: CustomData? = try dataDecoder.decode(data: Data())
        XCTAssertNil(result)
    }

    func testDataDecoderWithLargeData() throws {
        let largeData = String(repeating: "a", count: 10000)
        let jsonData = try JSONSerialization.data(withJSONObject: ["name": largeData, "id": 1])
        let result: CustomData? = try dataDecoder.decode(data: jsonData)
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.name, largeData)
    }

    func testDataDecoderWithSpecialCharacters() throws {
        let specialString = "Test with special chars: !@#$%^&*()_+-=[]{}|;':\",./<>?"
        let jsonData = try JSONSerialization.data(withJSONObject: ["name": specialString, "id": 1])
        let result: CustomData? = try dataDecoder.decode(data: jsonData)
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.name, specialString)
    }

    func testDataDecoderWithUnicodeCharacters() throws {
        let unicodeString = "Test with unicode: 🚀🌟🎉中文日本語한국어"
        let jsonData = try JSONSerialization.data(withJSONObject: ["name": unicodeString, "id": 1])
        let result: CustomData? = try dataDecoder.decode(data: jsonData)
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.name, unicodeString)
    }

    func testDataDecoderWithNestedObjects() throws {
        struct NestedData: Decodable {
            let id: Int
            let nested: CustomData
        }

        let nestedData = NestedData(id: 1, nested: CustomData(id: 2, name: "nested"))
        let jsonData = try JSONSerialization.data(
            withJSONObject: ["id": 1, "nested": ["id": 2, "name": "nested"]]
        )
        let result: NestedData? = try dataDecoder.decode(data: jsonData)
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.id, nestedData.id)
        XCTAssertEqual(result?.nested.id, nestedData.nested.id)
        XCTAssertEqual(result?.nested.name, nestedData.nested.name)
    }

    func testDataDecoderWithArrays() throws {
        struct ArrayData: Codable {
            let id: Int
            let items: [String]
        }
        let arrayData = ArrayData(id: 1, items: ["item1", "item2", "item3"])
        let jsonData = try JSONSerialization.data(
            withJSONObject: ["id": 1, "items": ["item1", "item2", "item3"]]
        )
        let result: ArrayData? = try dataDecoder.decode(data: jsonData)
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.id, arrayData.id)
        XCTAssertEqual(result?.items, arrayData.items)
    }

    func testDataDecoderWithCustomDecoder() throws {
        let customJSONDecoder = JSONDecoder()
        customJSONDecoder.keyDecodingStrategy = .useDefaultKeys
        let customDataDecoder = DataDecoder(decoder: customJSONDecoder)
        let customData = CustomData(id: 1, name: "test")
        let jsonData = try JSONSerialization.data(withJSONObject: ["id": 1, "name": "test"])
        let result: CustomData? = try customDataDecoder.decode(data: jsonData)
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.id, customData.id)
        XCTAssertEqual(result?.name, customData.name)
    }
}
