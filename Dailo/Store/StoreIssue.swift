import Foundation

struct StoreIssue: Identifiable, Sendable, Equatable {
    let id: UUID
    let message: String
    let occurredAt: Date

    init(id: UUID = UUID(), message: String, occurredAt: Date) {
        self.id = id
        self.message = message
        self.occurredAt = occurredAt
    }
}

enum StoreMutationError: LocalizedError {
    case taskNotFound
    case slotNotFound

    var errorDescription: String? {
        switch self {
        case .taskNotFound: "事项不存在"
        case .slotNotFound: "提醒时间点不存在"
        }
    }
}

enum StoreReadError: LocalizedError {
    case unsupportedSchema(Int)

    var errorDescription: String? {
        switch self {
        case let .unsupportedSchema(version):
            "不支持的数据版本 \(version)"
        }
    }
}
