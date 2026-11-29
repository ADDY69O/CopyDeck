import Foundation

/// A saved credential entry managed per tag in the built-in Password Manager.
public struct PasswordEntry: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var title: String
    public var username: String
    public var password: String
    public var url: String
    public var tag: String
    public var notes: String
    public let createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        username: String,
        password: String,
        url: String = "",
        tag: String = "",
        notes: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.username = username
        self.password = password
        self.url = url
        self.tag = tag
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// Generates a strong random password with zero external dependencies.
    public static func generateStrongPassword(length: Int = 18) -> String {
        let chars = Array("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#$%^&*_-+=")
        var result = ""
        result.reserveCapacity(length)
        for _ in 0..<length {
            if let ch = chars.randomElement() {
                result.append(ch)
            }
        }
        return result
    }
}

