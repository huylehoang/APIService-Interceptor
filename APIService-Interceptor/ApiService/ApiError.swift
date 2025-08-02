import Foundation

enum ApiError: Error {
    case requestIsCancelled
    case invalidURL
    case requiredAccessToken
    case requiredEncryptingData
    case requiredDecryptingData
    case networkRetryTimeout
    case missingApiKey
    case unsupportedRequest
    case unableToCreateMultipartData
    case badServerResponse
    case noDataFound
    case unknown
    case message(String)
    case error(Error)
}

extension ApiError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .requestIsCancelled: "Request Is Cancelled"
        case .invalidURL: "Invalid URL"
        case .requiredAccessToken: "Access Token Is Required"
        case .requiredEncryptingData: "Encrypting Data Is Required"
        case .requiredDecryptingData: "Decrypting Data Is Required"
        case .networkRetryTimeout: "Network Retrying Timeout"
        case .missingApiKey: "Missing API Key"
        case .unsupportedRequest: "Unsupported Request"
        case .unableToCreateMultipartData: "Unable To Create Multipart Data"
        case .badServerResponse: "Bad Server Response"
        case .noDataFound: "No Data Found"
        case .unknown: "Something Went Wrong!!!"
        case .message(let message): message
        case .error(let error): error.localizedDescription
        }
    }
}

extension ApiError: Equatable {
    public static func == (lhs: ApiError, rhs: ApiError) -> Bool {
        switch (lhs, rhs) {
        case (.requestIsCancelled, .requestIsCancelled),
             (.invalidURL, .invalidURL),
             (.requiredAccessToken, .requiredAccessToken),
             (.requiredEncryptingData, .requiredEncryptingData),
             (.requiredDecryptingData, .requiredDecryptingData),
             (.networkRetryTimeout, .networkRetryTimeout),
             (.missingApiKey, .missingApiKey),
             (.unsupportedRequest, .unsupportedRequest),
             (.unableToCreateMultipartData, .unableToCreateMultipartData),
             (.badServerResponse, .badServerResponse),
             (.noDataFound, .noDataFound),
             (.unknown, .unknown):
            return true
        case (.message(let lhsMessage), .message(let rhsMessage)):
            return lhsMessage == rhsMessage
        case (.error(let lhsError), .error(let rhsError)):
            return lhsError.localizedDescription == rhsError.localizedDescription
        default:
            return false
        }
    }
}
