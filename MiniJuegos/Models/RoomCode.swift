import Foundation

/// Código de sala de 4 caracteres, alfanumérico, sin 0/O/1/I.
enum RoomCode {
    /// Charset sin caracteres ambiguos.
    static let charset: [Character] = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
    static let length = 4

    static func random() -> String {
        var s = ""
        for _ in 0 ..< length {
            s.append(charset.randomElement()!)
        }
        return s
    }

    static func normalize(_ raw: String) -> String {
        let upper = raw.uppercased()
        let allowed = Set(charset)
        return String(upper.filter { allowed.contains($0) }.prefix(length))
    }

    static func isValid(_ code: String) -> Bool {
        guard code.count == length else { return false }
        let allowed = Set(charset)
        return code.allSatisfy { allowed.contains($0) }
    }
}
