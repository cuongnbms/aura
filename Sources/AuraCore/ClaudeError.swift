import Foundation

public enum ClaudeError: Error, Equatable {
    case api(status: Int, type: String, message: String)
    case refused
    case truncated
    case interrupted
}

extension ClaudeError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .api(401, _, _): "API key không hợp lệ hoặc đã hết hạn."
        case .api(_, "overloaded_error", _): "Claude đang quá tải. Hãy thử lại sau ít phút."
        case .api(let status, let type, let message): "Claude API báo lỗi \(status) (\(type)): \(message)"
        case .refused: "Claude từ chối xử lý đoạn văn bản này."
        case .truncated: "Kết quả bị cắt vì quá dài. Hãy chọn đoạn ngắn hơn."
        case .interrupted: "Kết nối bị ngắt trước khi có đủ kết quả."
        }
    }
}
