//
//  KeychainStore.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 9/25/25.
//
import Security
import Foundation

enum KeychainStore {
    static func set(_ value: String, key: String) {
        let q:[String:Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: Data(value.utf8)
        ]
        SecItemDelete(q as CFDictionary)
        SecItemAdd(q as CFDictionary, nil)
    }
    
    static func get(_ key:String) throws -> String {
        let q:[String:Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let st = SecItemCopyMatching(q as CFDictionary, &item)
        guard st == errSecSuccess,
              let d = item as? Data,
              let s = String(data: d, encoding: .utf8)
        else { throw NSError(domain: "Keychain", code: Int(st)) }
        return s
    }
}
