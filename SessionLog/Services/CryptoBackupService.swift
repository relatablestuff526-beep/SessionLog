import CryptoKit
import Foundation

enum CryptoBackupError: LocalizedError {
    case emptyPassphrase
    case invalidEnvelope
    case decryptionFailed

    var errorDescription: String? {
        switch self {
        case .emptyPassphrase:
            return "A passphrase is required to encrypt or decrypt a backup."
        case .invalidEnvelope:
            return "The selected file is not a valid SessionLog encrypted backup."
        case .decryptionFailed:
            return "Could not decrypt backup. Verify your passphrase and try again."
        }
    }
}

struct EncryptedBackupEnvelope: Codable {
    let version: Int
    let algorithm: String
    let saltBase64: String
    let ciphertextBase64: String
    let createdAt: String
}

/// Provides native AES-256-GCM authenticated encryption for user-initiated backups using CryptoKit.
/// Never logs passphrases or plaintext payloads.
enum CryptoBackupService {
    private static let saltLength = 32
    private static let info = Data("SessionLog-Backup-v6".utf8)

    static func encrypt(plaintext: Data, passphrase: String) throws -> Data {
        let trimmed = passphrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw CryptoBackupError.emptyPassphrase }

        var saltBytes = [UInt8](repeating: 0, count: saltLength)
        let status = SecRandomCopyBytes(kSecRandomDefault, saltLength, &saltBytes)
        let salt = status == errSecSuccess ? Data(saltBytes) : Data(UUID().uuidString.utf8)

        let key = deriveKey(passphrase: trimmed, salt: salt)
        let sealed = try AES.GCM.seal(plaintext, using: key)
        guard let combined = sealed.combined else {
            throw CryptoBackupError.invalidEnvelope
        }

        let formatter = ISO8601DateFormatter()
        let envelope = EncryptedBackupEnvelope(
            version: 1,
            algorithm: "AES-256-GCM-HKDF-SHA256",
            saltBase64: salt.base64EncodedString(),
            ciphertextBase64: combined.base64EncodedString(),
            createdAt: formatter.string(from: Date())
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(envelope)
    }

    static func decrypt(envelopeData: Data, passphrase: String) throws -> Data {
        let trimmed = passphrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw CryptoBackupError.emptyPassphrase }

        guard let envelope = try? JSONDecoder().decode(EncryptedBackupEnvelope.self, from: envelopeData),
              envelope.version == 1,
              let salt = Data(base64Encoded: envelope.saltBase64),
              let combined = Data(base64Encoded: envelope.ciphertextBase64) else {
            throw CryptoBackupError.invalidEnvelope
        }

        let key = deriveKey(passphrase: trimmed, salt: salt)
        do {
            let sealedBox = try AES.GCM.SealedBox(combined: combined)
            return try AES.GCM.open(sealedBox, using: key)
        } catch {
            throw CryptoBackupError.decryptionFailed
        }
    }

    static func makeEncryptedFile(from entries: [SessionEntry], passphrase: String) throws -> URL {
        let json = try ExportService.makeJSON(from: entries)
        let encrypted = try encrypt(plaintext: json, passphrase: passphrase)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("SessionLog-Encrypted-Backup.slbackup")
        try encrypted.write(to: url, options: .atomic)
        return url
    }

    private static func deriveKey(passphrase: String, salt: Data) -> SymmetricKey {
        // Stretch passphrase with iterated SHA-256 + HKDF-SHA256 using native CryptoKit.
        var digest = Data(passphrase.utf8)
        digest.append(salt)
        for _ in 0..<2_000 {
            digest = Data(SHA256.hash(data: digest))
        }
        let ikm = SymmetricKey(data: digest)
        return HKDF<SHA256>.deriveKey(
            inputKeyMaterial: ikm,
            salt: salt,
            info: info,
            outputByteCount: 32
        )
    }
}
