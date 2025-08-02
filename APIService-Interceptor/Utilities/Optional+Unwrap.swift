import Foundation

extension Optional {
    func unwrap(orThrow error: @autoclosure () -> Error) throws -> Wrapped {
        if let unwrapped = self { return unwrapped }
        throw error()
    }
}
