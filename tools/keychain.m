// What an app of one version does with passwords, for packaging/keychain_test.sh. Nothing here ever asks the user.
#include "../packages/macshell/mac/macshell.m"
#pragma clang diagnostic ignored "-Wdeprecated-declarations"

static const uint8_t *bytes(const char *text) { return (const uint8_t *)text; }

// VERSION is part of each build, so that macOS takes two of them for two apps.
int main(int argc, char **argv) {
    @autoreleasepool {
        SecKeychainSetUserInteractionAllowed(false);
        if (argc < 3) return 2;
        const char *does = argv[1], *of = argv[2];
        NSMutableDictionary *item = [@{(id)kSecClass: (id)kSecClassGenericPassword, (id)kSecAttrService: @"bloodtable", (id)kSecAttrAccount: @(of)} mutableCopy];
        CFTypeRef data = NULL;
        if (!strcmp(does, "set")) {
            item[(id)kSecValueData] = [@(argv[3]) dataUsingEncoding:NSUTF8StringEncoding];
            return SecItemAdd((__bridge CFDictionaryRef)item, NULL) != errSecSuccess;
        }
        if (!strcmp(does, "get")) {
            item[(id)kSecReturnData] = @YES;
            if (SecItemCopyMatching((__bridge CFDictionaryRef)item, &data) != errSecSuccess) { puts("refused by " VERSION); return 1; }
            printf("%.*s\n", (int)CFDataGetLength(data), CFDataGetBytePtr(data));
            return 0;
        }
        if (!strcmp(does, "forget")) return !blood_macshell_forget(bytes("bloodtable"), 10, bytes(of), strlen(of));
        return 2;
    }
}
