import Foundation

protocol ApiKeyRequiredType {}

final class ApiKeyInterceptor: InterceptorType {
    typealias KeyClosure = () async throws -> String
    private let keyClosure: KeyClosure

    init(keyClosure: @escaping KeyClosure) {
        self.keyClosure = keyClosure
    }

    func intercept<T: TargetType>(target: T) async throws -> T {
        guard target is ApiKeyRequiredType else {
            return target
        }
        let key = try await keyClosure()
        var target = target
        target.setValue(key, forParameterField: "key")
        return target
    }
}
