import Foundation

protocol UploadTargetType: AnyObject, TargetType {
    var uploadData: Data { get set }
    var progressHandler: ((Double) -> Void)? { get set }
}

extension UploadTargetType {
    var method: HTTPMethod {
        get { .post }
        set {}
    }
}

final class UploadTargetHandler: TargetHandlerType {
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
        guard let target = target as? any UploadTargetType else {
            return try await nextHandle(target: target)
        }
        let request = try target.createRequest()
        let session = sessionProvider.session(for: .background)
        let progressHandler = progressHandlerProvider.progressHandler
        target.progressHandler = progressHandler.progressHandler
        let (data, response) = try await session.upload(
            for: request,
            from: target.uploadData,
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
