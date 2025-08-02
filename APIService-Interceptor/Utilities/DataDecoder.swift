import Foundation

protocol DataDecoderType {
    func decode<T: Decodable>(data: Data) throws -> T?
}

final class DataDecoder: DataDecoderType {
    private let decoder: JSONDecoder

    static var defaultDecoder: JSONDecoder {
        let jsonDecoder = JSONDecoder()
        jsonDecoder.keyDecodingStrategy = .convertFromSnakeCase
        jsonDecoder.dateDecodingStrategy = .iso8601
        return jsonDecoder
    }

    init(decoder: JSONDecoder = DataDecoder.defaultDecoder) {
        self.decoder = decoder
    }

    func decode<T: Decodable>(data: Data) throws -> T? {
        if let data = try? decoder.decode(T.self, from: data) {
            return data
        }
        if let errorResponse = try? decoder.decode(ApiErrorResponse.self, from: data),
           let message = errorResponse.data.error.first?.msg {
            throw ApiError.message(message)
        }
        return EmptyData() as? T
    }
}

private struct ApiErrorResponse: Decodable {
    struct Error: Decodable {
        let error: [Message]
    }

    struct Message: Decodable {
        let msg: String
    }

    let data: Error
}
