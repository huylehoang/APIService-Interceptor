import XCTest
@testable import APIService_Interceptor

final class ChainedTargetHandlerProviderTests: XCTestCase {
    var chainedProvider: ChainedTargetHandlerProvider!
    var mockDefaultHandler: MockTargetHandler3!
    var mockHandler1: MockTargetHandler1!
    var mockHandler2: MockTargetHandler2!

    override func setUp() {
        super.setUp()
        mockDefaultHandler = MockTargetHandler3()
        mockHandler1 = MockTargetHandler1()
        mockHandler2 = MockTargetHandler2()
        chainedProvider = ChainedTargetHandlerProvider(
            defaultHandler: mockDefaultHandler,
            handlers: [mockHandler1, mockHandler2]
        )
    }

    override func tearDown() {
        chainedProvider = nil
        mockDefaultHandler = nil
        mockHandler1 = nil
        mockHandler2 = nil
        super.tearDown()
    }

    func testChainedTargetHandlerProviderConformance() {
        XCTAssertNotNil(chainedProvider)
        XCTAssertNotNil(chainedProvider.handler)
    }

    func testChainedTargetHandlerProviderInitialization() {
        let provider = ChainedTargetHandlerProvider()
        XCTAssertNotNil(provider)
        XCTAssertNotNil(provider.handler)
    }

    func testChainedTargetHandlerProviderDefaultHandler() {
        let defaultHandler = ChainedTargetHandlerProvider.defaultHandler
        XCTAssertNotNil(defaultHandler)
        XCTAssertTrue(defaultHandler is StandardTargetHandler)
    }

    func testChainedTargetHandlerProviderDefaultHandlers() {
        let defaultHandlers = ChainedTargetHandlerProvider.defaultHandlers
        XCTAssertEqual(defaultHandlers.count, 3)
        XCTAssertTrue(defaultHandlers[0] is UploadTargetHandler)
        XCTAssertTrue(defaultHandlers[1] is DownloadTargetHandler)
        XCTAssertTrue(defaultHandlers[2] is MultipartUploadHandler)
    }

    func testChainedTargetHandlerProviderDefaultHandlerType() {
        let defaultHandler = ChainedTargetHandlerProvider.defaultHandler
        XCTAssertNotNil(defaultHandler)
        XCTAssertTrue(defaultHandler is StandardTargetHandler)
        XCTAssertNil(defaultHandler.next)
    }

    func testChainedTargetHandlerProviderDefaultHandlersTypes() {
        let defaultHandlers = ChainedTargetHandlerProvider.defaultHandlers
        XCTAssertEqual(defaultHandlers.count, 3)
        XCTAssertTrue(defaultHandlers[0] is UploadTargetHandler)
        XCTAssertTrue(defaultHandlers[1] is DownloadTargetHandler)
        XCTAssertTrue(defaultHandlers[2] is MultipartUploadHandler)
        for handler in defaultHandlers {
            XCTAssertNil(handler.next)
        }
    }

    func testChainedTargetHandlerProviderWithCustomHandlers() {
        let customProvider = ChainedTargetHandlerProvider(
            defaultHandler: mockDefaultHandler,
            handlers: [mockHandler1, mockHandler2]
        )
        XCTAssertNotNil(customProvider.handler)
        XCTAssertTrue(customProvider.handler is MockTargetHandler1)
    }

    func testChainedTargetHandlerProviderWithEmptyHandlers() {
        let emptyProvider = ChainedTargetHandlerProvider(
            defaultHandler: mockDefaultHandler,
            handlers: []
        )
        XCTAssertNotNil(emptyProvider.handler)
        XCTAssertTrue(emptyProvider.handler is MockTargetHandler3)
    }

    func testChainedTargetHandlerProviderChainSetup() {
        XCTAssertTrue(chainedProvider.handler is MockTargetHandler1)
        XCTAssertTrue(mockHandler1.next is MockTargetHandler2)
        XCTAssertTrue(mockHandler2.next is MockTargetHandler3)
        XCTAssertNil(mockDefaultHandler.next)
    }

    func testChainedTargetHandlerProviderUpdateHandlers() {
        let newHandler1 = MockTargetHandler1()
        let newHandler2 = MockTargetHandler2()
        chainedProvider.updateHandlers([newHandler1, newHandler2])
        XCTAssertTrue(chainedProvider.handler is MockTargetHandler1)
        XCTAssertTrue(newHandler1.next is MockTargetHandler2)
        XCTAssertTrue(newHandler2.next is MockTargetHandler3)
    }

    func testChainedTargetHandlerProviderUpdateHandlersWithEmptyArray() {
        chainedProvider.updateHandlers([])
        XCTAssertTrue(chainedProvider.handler is MockTargetHandler3)
    }

    func testChainedTargetHandlerProviderUpdateDefaultHandler() {
        let newDefaultHandler = MockTargetHandler3()
        chainedProvider.updateDefaultdHandler(newDefaultHandler)
        XCTAssertTrue(chainedProvider.handler is MockTargetHandler1)
        XCTAssertTrue(mockHandler1.next is MockTargetHandler2)
        XCTAssertTrue(mockHandler2.next is MockTargetHandler3)
    }

    func testChainedTargetHandlerProviderAddHandler() {
        let newHandler = MockTargetHandler()
        chainedProvider.addHandler(newHandler)
        XCTAssertTrue(chainedProvider.handler is MockTargetHandler1)
        XCTAssertTrue(mockHandler1.next is MockTargetHandler2)
        XCTAssertTrue(mockHandler2.next is MockTargetHandler)
        XCTAssertTrue(newHandler.next is MockTargetHandler3)
    }

    func testChainedTargetHandlerProviderAddHandlerDuplicate() {
        chainedProvider.addHandler(mockHandler1)
        XCTAssertTrue(chainedProvider.handler is MockTargetHandler1)
        XCTAssertTrue(mockHandler1.next is MockTargetHandler2)
        XCTAssertTrue(mockHandler2.next is MockTargetHandler3)
    }

    func testChainedTargetHandlerProviderAddDefaultHandler() {
        chainedProvider.addHandler(mockDefaultHandler)
        XCTAssertTrue(chainedProvider.handler is MockTargetHandler1)
        XCTAssertTrue(mockHandler1.next is MockTargetHandler2)
        XCTAssertTrue(mockHandler2.next is MockTargetHandler3)
    }

    func testChainedTargetHandlerProviderWithSingleHandler() {
        let singleProvider = ChainedTargetHandlerProvider(
            defaultHandler: mockDefaultHandler,
            handlers: [mockHandler1]
        )
        XCTAssertTrue(singleProvider.handler is MockTargetHandler1)
        XCTAssertTrue(mockHandler1.next is MockTargetHandler3)
    }

    func testChainedTargetHandlerProviderWithDuplicateHandlers() {
        let duplicateProvider = ChainedTargetHandlerProvider(
            defaultHandler: mockDefaultHandler,
            handlers: [mockHandler1, mockHandler1, mockHandler2]
        )
        XCTAssertTrue(duplicateProvider.handler is MockTargetHandler1)
        XCTAssertTrue(mockHandler1.next is MockTargetHandler2)
        XCTAssertTrue(mockHandler2.next is MockTargetHandler3)
    }

    func testChainedTargetHandlerProviderWithDefaultHandlerInHandlers() {
        let providerWithDefault = ChainedTargetHandlerProvider(
            defaultHandler: mockDefaultHandler,
            handlers: [mockHandler1, mockDefaultHandler, mockHandler2]
        )
        XCTAssertTrue(providerWithDefault.handler is MockTargetHandler1)
        XCTAssertTrue(mockHandler1.next is MockTargetHandler2)
        XCTAssertTrue(mockHandler2.next is MockTargetHandler3)
    }
}
