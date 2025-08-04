import Foundation

final class MaintenanceInterceptor: InterceptorType {
    typealias IsMaintenanceClosure = () async -> Bool
    private let isMaintenanceClosure: IsMaintenanceClosure

    init(isMaintenanceClosure: @escaping IsMaintenanceClosure) {
        self.isMaintenanceClosure = isMaintenanceClosure
    }

    func intercept<T: TargetType>(target: T) async throws -> T {
        if await isMaintenanceClosure() {
            throw ApiError.requestIsCancelled
        }
        return target
    }
}
