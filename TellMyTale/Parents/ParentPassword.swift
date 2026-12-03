//
//  ParentPassword.swift
//  TellMyTale
//
//  The 6-digit parent password that guards For Parents, kept as a salted
//  hash in the Keychain, plus Face ID / Touch ID and iPad-passcode checks.
//

import CryptoKit
import Foundation
import LocalAuthentication
import Security

enum ParentPassword {
    static let length = 6

    private static let service = "TellMyTale.parentPassword"
    private static let account = "parent"
    /// Keychain items survive deleting the app, but this flag doesn't. If it's
    /// missing, the app was reinstalled and the old password is forgotten.
    private static let isSetKey = "parents.passwordIsSet"
    private static var cachedIsSet: Bool?

    /// Whether a grown-up has made a password yet.
    static var isSet: Bool {
        if let cachedIsSet { return cachedIsSet }
        let isSet = UserDefaults.standard.bool(forKey: isSetKey) && storedValue() != nil
        cachedIsSet = isSet
        return isSet
    }

    /// Call once at launch.
    static func forgetIfReinstalled() {
        if !UserDefaults.standard.bool(forKey: isSetKey) {
            SecItemDelete(baseQuery as CFDictionary)
        }
    }

    /// Saves a new password, replacing any old one.
    @discardableResult
    static func set(_ digits: String) -> Bool {
        var salt = Data(count: 16)
        let status = salt.withUnsafeMutableBytes {
            SecRandomCopyBytes(kSecRandomDefault, 16, $0.baseAddress!)
        }
        guard status == errSecSuccess else { return false }

        SecItemDelete(baseQuery as CFDictionary)
        var query = baseQuery
        query[kSecValueData as String] = salt + hash(digits, salt: salt)
        query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        guard SecItemAdd(query as CFDictionary, nil) == errSecSuccess else { return false }

        UserDefaults.standard.set(true, forKey: isSetKey)
        cachedIsSet = true
        return true
    }

    static func matches(_ digits: String) -> Bool {
        guard let stored = storedValue(), stored.count > 16 else { return false }
        let salt = Data(stored.prefix(16))
        return hash(digits, salt: salt) == Data(stored.dropFirst(16))
    }

    private static var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    private static func storedValue() -> Data? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }

    private static func hash(_ digits: String, salt: Data) -> Data {
        Data(SHA256.hash(data: salt + Data(digits.utf8)))
    }
}

/// Face ID, Touch ID and the iPad's own passcode.
enum ParentAuth {
    enum Biometry {
        case faceID, touchID, opticID

        var name: String {
            switch self {
            case .faceID: "Face ID"
            case .touchID: "Touch ID"
            case .opticID: "Optic ID"
            }
        }

        var symbol: String {
            switch self {
            case .faceID: "faceid"
            case .touchID: "touchid"
            case .opticID: "opticid"
            }
        }
    }

    /// The biometrics set up on this iPad, if any.
    static var biometry: Biometry? {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return nil
        }
        return switch context.biometryType {
        case .faceID: .faceID
        case .touchID: .touchID
        case .opticID: .opticID
        default: nil
        }
    }

    static func unlockWithBiometrics() async -> Bool {
        do {
            return try await LAContext().evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: "Unlock the grown-up settings."
            )
        } catch {
            return false
        }
    }

    enum OwnerCheck {
        case confirmed, noPasscode, cancelled
    }

    /// Asks for Face ID, Touch ID or the iPad's passcode, so a grown-up who
    /// forgot the parent password can pick a new one.
    static func confirmDeviceOwner() async -> OwnerCheck {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            return .noPasscode
        }
        do {
            let confirmed = try await context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: "Confirm it's you to pick a new parent password."
            )
            return confirmed ? .confirmed : .cancelled
        } catch {
            return .cancelled
        }
    }
}
