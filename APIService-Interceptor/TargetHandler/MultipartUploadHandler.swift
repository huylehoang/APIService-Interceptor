import Foundation

protocol MultipartUploadTargetType: AnyObject, TargetType {
    var multipartData: [String: Data] { get set }
    var progressHandler: ((Double) -> Void)? { get set }
}

extension MultipartUploadTargetType {
    var method: HTTPMethod {
        get { .post }
        set {}
    }
}

final class MultipartUploadHandler: TargetHandlerType {
    private let sessionProvider: SessionProviderType
    private let progressHandlerProvider: SessionProgressHandlerProviderType
    private let dataDecoder: DataDecoderType
    var next: TargetHandlerType?

    init(
        sessionProvider: SessionProviderType = SessionProvider.shared,
        progressHandlerProvider: SessionProgressHandlerProviderType =
        SessionProgressHandlerProvider(),
        dataDecoder: DataDecoderType = DataDecoder()
    ) {
        self.sessionProvider = sessionProvider
        self.progressHandlerProvider = progressHandlerProvider
        self.dataDecoder = dataDecoder
    }

    func handle<T: TargetType>(target: T) async throws -> TargetResponse<T.DataType> {
        guard let target = target as? any MultipartUploadTargetType else {
            return try await nextHandle(target: target)
        }
        var request = try target.createRequest()
        let session = sessionProvider.session(for: .background)
        let progressHandler = progressHandlerProvider.progressHandler
        target.progressHandler = progressHandler.progressHandler
        let boundary = createBoundary()
        encodeBoundary(boundary, in: &request)
        let (data, response) = try await session.upload(
            for: request,
            from: try createMultipartBody(multipartData: target.multipartData, boundary: boundary),
            delegate: progressHandler
        )
        guard let response = response as? HTTPURLResponse else {
            throw ApiError.badServerResponse
        }
        return TargetResponse(
            response: try dataDecoder.decode(data: data),
            data: data,
            statusCode: response.statusCode
        )
    }
}

private extension MultipartUploadHandler {
    func createBoundary() -> String {
        "Boundary-\(UUID().uuidString)"
    }

    func encodeBoundary(_ boundary: String, in request: inout URLRequest) {
        request.setValue(
            "multipart/form-data; boundary=\(boundary)",
            forHTTPHeaderField: "Content-Type"
        )
    }

    func createMultipartBody(multipartData: [String: Data], boundary: String) throws -> Data {
        var body = Data()
        for (key, value) in multipartData {
            // Add boundary
            let boundaryData = try "--\(boundary)\r\n"
                .data(using: .utf8)
                .unwrap(orThrow: ApiError.unableToCreateMultipartData)
            body.append(boundaryData)
            // Set content disposition with the key as the form field name
            let contentDisposition = try "Content-Disposition: form-data; name=\"\(key)\"\r\n"
                .data(using: .utf8)
                .unwrap(orThrow: ApiError.unableToCreateMultipartData)
            body.append(contentDisposition)
            // Add content type header
            let contentType = try "Content-Type: application/octet-stream\r\n\r\n"
                .data(using: .utf8)
                .unwrap(orThrow: ApiError.unableToCreateMultipartData)
            body.append(contentType)
            // Append actual data
            body.append(value)
            // Add newline after data
            let rn = try "\r\n"
                .data(using: .utf8)
                .unwrap(orThrow: ApiError.unableToCreateMultipartData)
            body.append(rn)
        }
        // Add the final boundary
        let finalBoundaryData = try "--\(boundary)--\r\n"
            .data(using: .utf8)
            .unwrap(orThrow: ApiError.unableToCreateMultipartData)
        body.append(finalBoundaryData)
        return body
    }
}
