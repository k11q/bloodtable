// Keeps the key that signs updates, in the Keychain of the Mac that releases, and signs with it. packaging/sign.sh runs this.
//   sign make           makes the key once, and prints the public one
//   sign public         prints the public one
//   sign file PATH      prints the signature of a file
// With --test in front, a key that everybody knows takes its place, and the Keychain is not used.
import CryptoKit
import Foundation
import Security

let service = "bloodtable update key"

func stop(_ why: String) -> Never { FileHandle.standardError.write(Data((why + "\n").utf8)); exit(1) }
func hex(_ data: Data) -> String { data.map { String(format: "%02x", $0) }.joined() }

func make() -> Curve25519.Signing.PrivateKey {
    let key = Curve25519.Signing.PrivateKey()
    var access: SecAccess?
    // No app is on the list, not even this one, so macOS asks for the password of the Mac each time.
    guard SecAccessCreate(service as CFString, [] as CFArray, &access) == errSecSuccess, let access else { stop("macOS made no access rules for the key.") }
    // As text, so that Keychain Access can show it for a copy in a safe place.
    let item: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: "ed25519", kSecAttrLabel: service,
                                 kSecValueData: Data(hex(key.rawRepresentation).utf8), kSecAttrAccess: access]
    let status = SecItemAdd(item as CFDictionary, nil)
    if status == errSecDuplicateItem { stop("There is a key already. A new one would leave everybody who has the app without updates.") }
    if status != errSecSuccess { stop("The key could not be saved in the Keychain: \(status)") }
    return key
}

func saved() -> Curve25519.Signing.PrivateKey {
    var found: CFTypeRef?
    let query: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: "ed25519", kSecReturnData: true]
    let status = SecItemCopyMatching(query as CFDictionary, &found)
    if status == errSecItemNotFound { stop("There is no key in this Keychain. Make it once with: packaging/sign.sh key") }
    guard status == errSecSuccess, let text = (found as? Data).flatMap({ String(data: $0, encoding: .utf8) }), text.count == 64 else { stop("The key could not be read: \(status)") }
    var bytes = Data(), at = text.startIndex
    while at < text.endIndex { let next = text.index(at, offsetBy: 2); guard let b = UInt8(text[at..<next], radix: 16) else { stop("The key is damaged.") }; bytes.append(b); at = next }
    guard let key = try? Curve25519.Signing.PrivateKey(rawRepresentation: bytes) else { stop("The key is damaged.") }
    return key
}

var words = Array(CommandLine.arguments.dropFirst())
let test = words.first == "--test"
if test { words.removeFirst() }
func key() -> Curve25519.Signing.PrivateKey { test ? try! Curve25519.Signing.PrivateKey(rawRepresentation: Data(repeating: 7, count: 32)) : saved() }

switch (words.first, words.count) {
case ("make", 1): print(hex((test ? key() : make()).publicKey.rawRepresentation))
case ("public", 1): print(hex(key().publicKey.rawRepresentation))
case ("file", 2):
    guard let data = FileManager.default.contents(atPath: words[1]), let made = try? key().signature(for: data) else { stop("\(words[1]) could not be signed.") }
    print(hex(made))
default: stop("usage: sign make | public | file PATH")
}
