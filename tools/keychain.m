// What an app of one version does with passwords, for packaging/keychain_test.sh. Nothing here ever asks the user.
#include "../packages/macshell/mac/macshell.m"
#pragma clang diagnostic ignored "-Wdeprecated-declarations"

static const uint8_t *bytes(const char *text) { return (const uint8_t *)text; }

// VERSION is part of each build, so that macOS takes two of them for two apps.
int main(int argc, char **argv) {
    @autoreleasepool {
        SecKeychainSetUserInteractionAllowed(false);
        if (argc == 2 && !strcmp(argv[1], "--keep-passwords")) return !blood_macshell_keep(bytes("bloodtable"), 10);
        if (argc < 3) return 2;
        const char *does = argv[1], *of = argv[2];
        NSString *service = @"bloodtable";
        CFTypeRef data = NULL;
        if (!strcmp(does, "set")) return SecItemAdd((__bridge CFDictionaryRef)with(item(service, @(of)), @{(id)kSecValueData: [@(argv[3]) dataUsingEncoding:NSUTF8StringEncoding]}), NULL) != errSecSuccess;
        if (!strcmp(does, "get")) {
            if (SecItemCopyMatching((__bridge CFDictionaryRef)with(item(service, @(of)), @{(id)kSecReturnData: @YES}), &data) != errSecSuccess) { puts("refused by " VERSION); return 1; }
            printf("%.*s\n", (int)CFDataGetLength(data), CFDataGetBytePtr(data));
            return 0;
        }
        if (!strcmp(does, "forget")) return !blood_macshell_forget(bytes("bloodtable"), 10, bytes(of), strlen(of));
        if (!strcmp(does, "give")) { printf("%d", blood_macshell_gather(bytes("bloodtable"), 10)); puts(blood_macshell_give(bytes(of), strlen(of)) ? "" : " failed"); return 0; }
        return 2;
    }
}
