import XCTest
@testable import APIService_Interceptor

struct MockParameters: ParametersType {
    let id: Int
    let name: String
    let isActive: Bool
    let tags: [String]
    let metadata: [String: String]
}

struct EmptyParameters: ParametersType {
}

struct SimpleParameters: ParametersType {
    let value: String
}

struct ComplexParameters: ParametersType {
    let id: Int
    let name: String
    let optionalValue: String?
    let arrayValue: [Int]
    let dictValue: [String: Any]
    enum CodingKeys: String, CodingKey {
        case id, name, optionalValue, arrayValue, dictValue
    }
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encodeIfPresent(optionalValue, forKey: .optionalValue)
        try container.encode(arrayValue, forKey: .arrayValue)
        try container.encode(dictValue.description, forKey: .dictValue)
    }
}

final class ParametersTypeTests: XCTestCase {
    func testToParametersWithDefaultEncoder() {
        let mockParams = MockParameters(
            id: 1,
            name: "test_name",
            isActive: true,
            tags: ["tag1", "tag2"],
            metadata: ["key1": "value1", "key2": "value2"]
        )
        let parameters = mockParams.toParameters()
        XCTAssertEqual(parameters["id"] as? Int, 1)
        XCTAssertEqual(parameters["name"] as? String, "test_name")
        XCTAssertEqual(parameters["isActive"] as? Bool, true)
        XCTAssertEqual(parameters["tags"] as? [String], ["tag1", "tag2"])
        XCTAssertEqual(parameters["metadata"] as? [String: String], ["key1": "value1", "key2": "value2"])
    }

    func testToParametersWithCustomEncoder() {
        let customEncoder = JSONEncoder()
        customEncoder.keyEncodingStrategy = .useDefaultKeys
        let mockParams = MockParameters(
            id: 42,
            name: "custom_test",
            isActive: false,
            tags: ["custom_tag"],
            metadata: ["custom_key": "custom_value"]
        )
        let parameters = mockParams.toParameters(encoder: customEncoder)
        XCTAssertEqual(parameters["id"] as? Int, 42)
        XCTAssertEqual(parameters["name"] as? String, "custom_test")
        XCTAssertEqual(parameters["isActive"] as? Bool, false)
        XCTAssertEqual(parameters["tags"] as? [String], ["custom_tag"])
        XCTAssertEqual(parameters["metadata"] as? [String: String], ["custom_key": "custom_value"])
    }

    func testToParametersWithEmptyStruct() {
        let emptyParams = EmptyParameters()
        let parameters = emptyParams.toParameters()
        XCTAssertTrue(parameters.isEmpty)
    }

    func testToParametersWithSimpleStruct() {
        let simpleParams = SimpleParameters(value: "simple_value")
        let parameters = simpleParams.toParameters()
        XCTAssertEqual(parameters["value"] as? String, "simple_value")
        XCTAssertEqual(parameters.count, 1)
    }

    func testToParametersWithComplexStruct() {
        let complexParams = ComplexParameters(
            id: 100,
            name: "complex_name",
            optionalValue: "optional_value",
            arrayValue: [1, 2, 3, 4, 5],
            dictValue: ["nested_key": "nested_value"]
        )
        let parameters = complexParams.toParameters()
        XCTAssertEqual(parameters["id"] as? Int, 100)
        XCTAssertEqual(parameters["name"] as? String, "complex_name")
        XCTAssertEqual(parameters["optionalValue"] as? String, "optional_value")
        XCTAssertEqual(parameters["arrayValue"] as? [Int], [1, 2, 3, 4, 5])
        XCTAssertEqual(parameters["dictValue"] as? String, "[\"nested_key\": \"nested_value\"]")
    }

    func testToParametersWithNilOptionalValue() {
        let complexParams = ComplexParameters(
            id: 200,
            name: "nil_test",
            optionalValue: nil,
            arrayValue: [],
            dictValue: [:]
        )
        let parameters = complexParams.toParameters()
        XCTAssertEqual(parameters["id"] as? Int, 200)
        XCTAssertEqual(parameters["name"] as? String, "nil_test")
        XCTAssertNil(parameters["optionalValue"])
        XCTAssertEqual(parameters["arrayValue"] as? [Int], [])
        XCTAssertEqual(parameters["dictValue"] as? String, "[:]")
    }

    func testToParametersWithSpecialCharacters() {
        let mockParams = MockParameters(
            id: 999,
            name: "test@#$%^&*()",
            isActive: true,
            tags: ["tag@#$%", "tag^&*()"],
            metadata: ["key@#$%": "value^&*()"]
        )
        let parameters = mockParams.toParameters()
        XCTAssertEqual(parameters["id"] as? Int, 999)
        XCTAssertEqual(parameters["name"] as? String, "test@#$%^&*()")
        XCTAssertEqual(parameters["isActive"] as? Bool, true)
        XCTAssertEqual(parameters["tags"] as? [String], ["tag@#$%", "tag^&*()"])
        XCTAssertEqual(parameters["metadata"] as? [String: String], ["key@#$%": "value^&*()"])
    }

    func testToParametersWithUnicodeCharacters() {
        let mockParams = MockParameters(
            id: 123,
            name: "测试名称",
            isActive: false,
            tags: ["标签1", "标签2"],
            metadata: ["键1": "值1", "键2": "值2"]
        )
        let parameters = mockParams.toParameters()
        XCTAssertEqual(parameters["id"] as? Int, 123)
        XCTAssertEqual(parameters["name"] as? String, "测试名称")
        XCTAssertEqual(parameters["isActive"] as? Bool, false)
        XCTAssertEqual(parameters["tags"] as? [String], ["标签1", "标签2"])
        XCTAssertEqual(parameters["metadata"] as? [String: String], ["键1": "值1", "键2": "值2"])
    }

    func testToParametersWithLargeData() {
        let largeDict = Dictionary(uniqueKeysWithValues: (1...100)
            .map { ("key\($0)", "value\($0)") })
        let mockParams = MockParameters(
            id: 9999,
            name: "large_data_test",
            isActive: true,
            tags: Array(1...100).map { "tag\($0)" },
            metadata: largeDict
        )
        let parameters = mockParams.toParameters()
        XCTAssertEqual(parameters["id"] as? Int, 9999)
        XCTAssertEqual(parameters["name"] as? String, "large_data_test")
        XCTAssertEqual(parameters["isActive"] as? Bool, true)
        XCTAssertEqual(parameters["tags"] as? [String], Array(1...100).map { "tag\($0)" })
        XCTAssertEqual(parameters["metadata"] as? [String: String], largeDict)
    }

    func testToParametersWithNumericTypes() {
        struct NumericParameters: ParametersType {
            let intValue: Int
            let doubleValue: Double
            let floatValue: Float
            let boolValue: Bool
        }
        let numericParams = NumericParameters(
            intValue: 42,
            doubleValue: 3.14159,
            floatValue: 2.718,
            boolValue: true
        )
        let parameters = numericParams.toParameters()
        XCTAssertEqual(parameters["intValue"] as? Int, 42)
        XCTAssertEqual(parameters["doubleValue"] as? Double, 3.14159)
        XCTAssertEqual(parameters["floatValue"] as? Double, 2.718)
        XCTAssertEqual(parameters["boolValue"] as? Bool, true)
    }

    func testToParametersWithDate() {
        struct DateParameters: ParametersType {
            let date: Date
        }
        let testDate = Date(timeIntervalSince1970: 1234567890)
        let dateParams = DateParameters(date: testDate)
        let parameters = dateParams.toParameters()
        XCTAssertNotNil(parameters["date"])
    }
}
