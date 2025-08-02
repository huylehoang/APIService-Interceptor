import Foundation
@testable import APIService_Interceptor

class MockFileManager: FileManagerType {
    var fileExistsResult = false
    var fileExistsCalled = false
    var fileExistsPath: String?
    var moveItemShouldThrow = false
    var moveItemError: ApiError = .unknown
    var moveItemCalled = false
    var moveItemSrcURL: URL?
    var moveItemDstURL: URL?
    var removeItemShouldThrow = false
    var removeItemError: ApiError = .unknown
    var removeItemCalled = false
    var removeItemURL: URL?
    
    func fileExists(atPath path: String) -> Bool {
        fileExistsCalled = true
        fileExistsPath = path
        return fileExistsResult
    }
    
    func moveItem(at srcURL: URL, to dstURL: URL) throws {
        moveItemCalled = true
        moveItemSrcURL = srcURL
        moveItemDstURL = dstURL
        if moveItemShouldThrow {
            throw moveItemError
        }
    }
    
    func removeItem(at url: URL) throws {
        removeItemCalled = true
        removeItemURL = url
        if removeItemShouldThrow {
            throw removeItemError
        }
    }
}
