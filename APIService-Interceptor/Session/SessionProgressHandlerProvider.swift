import Foundation

protocol SessionProgressHandlerProviderType {
    var progressHandler: SessionProgressHandlerType { get }
}

struct SessionProgressHandlerProvider: SessionProgressHandlerProviderType {
    var progressHandler: SessionProgressHandlerType {
        SessionProgressHandler()
    }

    init() {}
}
