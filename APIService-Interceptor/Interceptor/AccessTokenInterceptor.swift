import Foundation

enum AuthorizationType {
    case bearer
    case custom(String)

    var value: String {
        switch self {
        case .bearer:
            return "Bearer"
        case .custom(let custom):
            return custom
        }
    }
}

protocol AccessTokenAuthorizationType {
    var authorizationType: AuthorizationType? { get }
}

final class AccessTokenInterceptor: InterceptorType {
    private let tokenProvider: TokenProviderType
    private let requester: TargetRequesterType
    private let state = StateActor()

    init(tokenProvider: TokenProviderType, requester: TargetRequesterType) {
        self.tokenProvider = tokenProvider
        self.requester = requester
    }

    func intercept<T: TargetType>(target: T) async throws -> T {
        guard
            let authorizable = target as? AccessTokenAuthorizationType,
            let authorizationType = authorizable.authorizationType
        else {
            return target
        }
        let token = try tokenProvider.getAccessToken()
        var target = target
        let value = authorizationType.value + " " + token
        target.setValue(value, forHeaderField: "Authorization")
        return target
    }

    func intercept<T: TargetType>(
        response: TargetResponse<T.DataType>,
        target: T
    ) async throws -> TargetResponse<T.DataType> {
        guard response.statusCode == 401 else {
            return response
        }
        guard
            let authorizable = target as? AccessTokenAuthorizationType,
            authorizable.authorizationType != nil
        else {
            throw ApiError.requiredAccessToken
        }
        return try await handleTokenRefreshAndRetry(target: target)
    }
}

private extension AccessTokenInterceptor {
    func handleTokenRefreshAndRetry<T: TargetType>(
        target: T
    ) async throws -> TargetResponse<T.DataType> {
        try await withCheckedThrowingContinuation { continuation in
            Task {
                do {
                    let request = PendingRequest(
                        target: target,
                        continuation: continuation,
                        intercept: { [weak self] in
                           try await self?.intercept(target: $0) ?? { throw ApiError.unknown }()
                        }
                    )
                    // Check if a refresh is already in progress
                    if await state.isRefreshingToken {
                        // Queue the request if a refresh is already in progress
                        await state.addPendingRequest(request)
                    } else {
                        await state.startTokenRefresh()
                        // add current request
                        await state.addPendingRequest(request)
                        try await tokenProvider.refreshAccessToken()
                        // Once refreshed, retry pending requests
                        await processPendingRequests()
                    }
                } catch {
                    await completePendingRequests(with: .failure(error))
                }
            }
        }
    }

    func completePendingRequests(with result: Result<Any, Error>) async {
        let pendingRequests = await state.consumePendingRequests()
        for request in pendingRequests {
            request.resume(with: result)
        }
        await state.stopTokenRefresh()
    }

    func processPendingRequests() async {
        let pendingRequests = await state.consumePendingRequests()
        // Retry each queued request with updated token
        for request in pendingRequests {
            Task {
                await request.resumeRequest(with: requester)
            }
        }
        await state.stopTokenRefresh()
    }
}

private extension AccessTokenInterceptor {
    struct PendingRequest<T: TargetType> {
        let target: T
        let continuation: CheckedContinuation<TargetResponse<T.DataType>, Error>
        let intercept: (T) async throws -> T

        func resumeRequest(with requester: TargetRequesterType) async {
            do {
                // Use the intercept closure to set the updated access token on the target
                let target = try await intercept(target)
                // Send the intercepted target request through the requester
                let response = try await requester.request(target: target)
                continuation.resume(returning: response)
            } catch {
                continuation.resume(throwing: error)
            }
        }

        func resume(with result: Result<Any, Error>) {
            switch result {
            case .success(let response as TargetResponse<T.DataType>):
                continuation.resume(returning: response)
            case .failure(let error):
                continuation.resume(throwing: error)
            default:
                continuation.resume(throwing: ApiError.unknown)
            }
        }
    }

    struct AnyPendingRequest {
        private let resumeClosure: (Result<Any, Error>) -> Void
        private let resumeRequestClosure: (TargetRequesterType) async -> Void

        init<T: TargetType>(_ request: PendingRequest<T>) {
            resumeClosure = { result in request.resume(with: result) }
            resumeRequestClosure = { requester in await request.resumeRequest(with: requester) }
        }

        func resume(with result: Result<Any, Error>) {
            resumeClosure(result)
        }

        func resumeRequest(with requester: TargetRequesterType) async {
            await resumeRequestClosure(requester)
        }
    }

    actor StateActor {
        private(set) var isRefreshingToken = false
        private var pendingRequests = [AnyPendingRequest]()

        func startTokenRefresh() {
            isRefreshingToken = true
        }

        func stopTokenRefresh() {
            isRefreshingToken = false
        }

        func addPendingRequest<T: TargetType>(_ request: PendingRequest<T>) {
            pendingRequests.append(AnyPendingRequest(request))
        }

        func consumePendingRequests() -> [AnyPendingRequest] {
            defer { pendingRequests.removeAll() }
            return pendingRequests
        }
    }
}
