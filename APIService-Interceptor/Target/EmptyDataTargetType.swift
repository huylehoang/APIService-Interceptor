import Foundation

protocol EmptyDataTargetType: TargetType where DataType == EmptyData {}

struct EmptyData: Decodable {}
