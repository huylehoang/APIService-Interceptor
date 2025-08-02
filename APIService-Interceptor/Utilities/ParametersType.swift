import Foundation

protocol ParametersType: Encodable {
    func toParameters(encoder: JSONEncoder) -> [String: Any]
}

extension ParametersType {
    func toParameters(encoder: JSONEncoder = JSONEncoder()) -> [String: Any] {
        var parameters = [String: Any]()
        // Try encoding the object and serializing to a dictionary
        if let data = try? encoder.encode(self),
           let jsonObject = try? JSONSerialization.jsonObject(with: data, options: .allowFragments)
            as? [String: Any] {
            parameters = jsonObject
        }
        return parameters
    }
}
