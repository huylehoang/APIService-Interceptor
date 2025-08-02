import Foundation

protocol TargetHandlerType: AnyObject {
    var next: TargetHandlerType? { get set }
    func handle<T: TargetType>(target: T) async throws -> TargetResponse<T.DataType>
}

extension TargetHandlerType {
    var next: TargetHandlerType? {
        get { nil }
        set {}
    }

    @discardableResult
    func setNext(_ handler: TargetHandlerType) -> TargetHandlerType {
        self.next = handler
        return handler
    }

    func nextHandle<T: TargetType>(target: T) async throws -> TargetResponse<T.DataType> {
        try await next?.handle(target: target) ?? { throw ApiError.unsupportedRequest }()
     }
}
