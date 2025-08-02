import Foundation

protocol TargetHandlerProviderType {
    var handler: TargetHandlerType { get }
}

final class ChainedTargetHandlerProvider: TargetHandlerProviderType {
    private var defaultHandler: TargetHandlerType
    private var handlers: [TargetHandlerType]
    private(set) var handler: TargetHandlerType

    /// Provides the default handler
    static var defaultHandler: TargetHandlerType {
        StandardTargetHandler()
    }

    /// Provides the default handlers
    static var defaultHandlers: [TargetHandlerType] {
        [
            UploadTargetHandler(),
            DownloadTargetHandler(),
            MultipartUploadHandler()
        ]
    }

    init(
        defaultHandler: TargetHandlerType = ChainedTargetHandlerProvider.defaultHandler,
        handlers: [TargetHandlerType] = ChainedTargetHandlerProvider.defaultHandlers
    ) {
        self.defaultHandler = defaultHandler
        self.handlers = handlers.uniqueAndIngnore(defaultHandler)
        handler = defaultHandler
        updateHandler()
    }

    // Method to update the handlers
    func updateHandlers(_ handlers: [TargetHandlerType]) {
        self.handlers = handlers.uniqueAndIngnore(defaultHandler)
        updateHandler() // Rebuild the chain when handlers are updated
    }

    // Method to update the default handler
    func updateDefaultdHandler(_ handler: TargetHandlerType) {
        defaultHandler = handler
        handlers = handlers.ignore(handler)
        updateHandler() // Rebuild the chain when default handler is updated
    }

    // Method to add a new handler
    func addHandler(_ handler: TargetHandlerType) {
        if handler !== defaultHandler && !handlers.contains(where: { $0 === handler }) {
            handlers.append(handler)
            updateHandler() // Rebuild the chain with the new handler added
        }
    }
}

private extension ChainedTargetHandlerProvider {
    func updateHandler() {
        guard !handlers.isEmpty else {
            self.handler = defaultHandler
            return
        }
        // Start the chain with the first handler in the handlers array
        var currentHandler = handlers[0]
        // Link each handler in the array
        for handler in handlers.dropFirst() {
            currentHandler = currentHandler.setNext(handler)
        }
        // Set the standardHandler as the last handler
        currentHandler.setNext(defaultHandler)
        // The head of the chain is now the first handler in the handlers array
        self.handler = handlers[0]
    }
}

private extension [TargetHandlerType] {
    func ignore(_ handler: TargetHandlerType) -> [TargetHandlerType] {
        filter { $0 !== handler }
    }

    func uniqueAndIngnore(_ handler: TargetHandlerType) -> [TargetHandlerType] {
        var seen: [ObjectIdentifier: TargetHandlerType] = [:]
        return filter {
            let id = ObjectIdentifier($0)
            if seen[id] == nil && $0 !== handler {
                seen[id] = $0
                return true
            }
            return false
        }
    }
}
