import Foundation

protocol ApiServiceType {
    func request<T: TargetType>(target: T) async -> Result<T.DataType, Error>
}

final class ApiService: ApiServiceType {
    public static let shared = ApiService()

    private var requester: TargetRequesterType = TargetRequester()
    private var interceptorPipeline: InterceptorType = InterceptorPipeline()

    private init() {}

    public func set(requester: TargetRequesterType) {
        self.requester = requester
    }

    public func set(interceptorPipeline: InterceptorType) {
        self.interceptorPipeline = interceptorPipeline
    }

    public func request<T: TargetType>(target: T) async -> Result<T.DataType, Error> {
        let result: Result<T.DataType, Error>
        do {
            // Apply target interceptors
            let target = try await interceptorPipeline.intercept(target: target)
            // Apply response interceptors
            let response = try await interceptorPipeline.intercept(
                response: try await requester.request(target: target),
                target: target
            )
            if let response = response.response {
                result = .success(response)
            } else {
                result = .failure(ApiError.noDataFound)
            }
        } catch {
            result = .failure(error)
        }
        // Apply result interceptors
        return await interceptorPipeline.intercept(
            result: result,
            target: target,
            retryClosure: { [weak self] in await self?.retryRequest(target: target) ?? result }
        )
    }
}

private extension ApiService {
    func retryRequest<T: TargetType>(target: T) async -> Result<T.DataType, Error> {
        do {
            guard let response = try await requester.request(target: target).response else {
                return .failure(ApiError.noDataFound)
            }
            return .success(response)
        } catch {
            return .failure(error)
        }
    }
}
