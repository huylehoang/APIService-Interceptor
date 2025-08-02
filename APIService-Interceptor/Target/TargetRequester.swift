import Foundation

protocol TargetRequesterType {
    func request<T: TargetType>(target: T) async throws -> TargetResponse<T.DataType>
}

final class TargetRequester: TargetRequesterType {
    private let handlerProvider: TargetHandlerProviderType

    init(handlerProvider: TargetHandlerProviderType = ChainedTargetHandlerProvider()) {
        self.handlerProvider = handlerProvider
    }

    func request<T: TargetType>(target: T) async throws -> TargetResponse<T.DataType> {
        try await handlerProvider.handler.handle(target: target)
    }
}
