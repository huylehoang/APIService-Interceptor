import Foundation

protocol Session {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
    func download(
        for request: URLRequest,
        delegate: URLSessionTaskDelegate?
    ) async throws -> (URL, URLResponse)
    func upload(
        for request: URLRequest,
        from bodyData: Data,
        delegate: URLSessionTaskDelegate?
    ) async throws -> (Data, URLResponse)
}

extension URLSession: Session {}

enum SessionType {
    case standard, background
}

protocol SessionProviderType {
    func session(for type: SessionType) -> Session
}

final class SessionProvider: SessionProviderType {
    // Shared singleton instance
    static let shared = SessionProvider()

    private let sessionDelegate = SessionDelegate()
    private let backgroundIdentifier = "apiservice.interceptor.background.session"

    private let delegateQueue: OperationQueue = {
        let operationQueue = OperationQueue()
        operationQueue.maxConcurrentOperationCount = 1
        operationQueue.qualityOfService = .default
        operationQueue.name = "apiservice.interceptor.sessiondelegate"
        return operationQueue
    }()

    private lazy var session = URLSession(
        configuration: .default,
        delegate: sessionDelegate,
        delegateQueue: delegateQueue
    )

    // Background sessions for different task types
    private lazy var backgroundSession = URLSession(
        configuration: .background(withIdentifier: backgroundIdentifier),
        delegate: sessionDelegate,
        delegateQueue: delegateQueue
    )

    // Private initializer to prevent direct instantiation
    private init() {}

    func session(for type: SessionType) -> Session {
        switch type {
        case .standard:
            session
        case .background:
            backgroundSession
        }
    }

    func addDelegate(_ delegate: URLSessionDelegate) {
        sessionDelegate.addDelegate(delegate)
    }

    func updateSessionConfiguration(
        for type: SessionType,
        block: (URLSessionConfiguration) -> Void
    ) {
        switch type {
        case .standard:
            updateDefaultSessionConfiguration(block: block)
        case .background:
            updateBackgroundSessionConfiguration(block: block)
        }

    }

    private func updateDefaultSessionConfiguration(block: (URLSessionConfiguration) -> Void) {
        let configuration = URLSessionConfiguration.default
        block(configuration)
        session = URLSession(
            configuration: configuration,
            delegate: sessionDelegate,
            delegateQueue: delegateQueue
        )
    }

    private func updateBackgroundSessionConfiguration(block: (URLSessionConfiguration) -> Void) {
        let configuration = URLSessionConfiguration.background(withIdentifier: backgroundIdentifier)
        block(configuration)
        backgroundSession = URLSession(
            configuration: configuration,
            delegate: sessionDelegate,
            delegateQueue: delegateQueue
        )
    }
}

// MARK: - SessionDelegate
private final class SessionDelegate: NSObject, URLSessionDelegate {
    private var delegates = [URLSessionDelegate]()
    private var uniqueDelegates = Set<ObjectIdentifier>() // Tracks uniqueness

    func addDelegate(_ delegate: URLSessionDelegate) {
        let typeId = ObjectIdentifier(type(of: delegate))
        // Only add if the interceptor type is unique
        if uniqueDelegates.insert(typeId).inserted {
            delegates.append(delegate)
        }
    }

    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        for delegate in delegates {
            delegate.urlSession?(
                session,
                didReceive: challenge,
                completionHandler: completionHandler
            )
        }
    }
}
