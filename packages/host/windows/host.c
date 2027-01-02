// The system calls that Blood's library does not have. What host.m does with AppKit is missing on Windows, or is in Blood.
#include <windows.h>
#include <shellapi.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <wincred.h>

// `ui` watches no files here, and only other programs wake the window, which cannot reach it yet.
int32_t blood_host_fd(void) { return -1; }
void blood_host_wake(void) {}
uint32_t blood_host_take(void) { return 0; }

// Terminals are not there yet.
int32_t blood_host_foreground(int32_t fd) { (void)fd; return 0; }

// New files have the rights of their folder, which is one of the user.
void blood_host_alone(void) {}

static DWORD WINAPI end_later(void *ms) { Sleep((DWORD)(uintptr_t)ms); ExitProcess(1); }

// Only for the first call. Nothing here runs by the clock yet.
void blood_host_end_after(uint32_t seconds) {
    HANDLE thread = CreateThread(NULL, 0, end_later, (void *)(uintptr_t)(seconds * 1000u), 0, NULL);
    if (thread) CloseHandle(thread);
}

// As Windows writes it, to be freed. Ends with two zeros, as a list of files does. NULL if it cannot be written so.
static wchar_t *widened(const uint8_t *text, uint64_t len) {
    if (len == 0 || len > INT32_MAX) return NULL;
    int n = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, (const char *)text, (int)len, NULL, 0);
    wchar_t *wide = n > 0 ? calloc((size_t)n + 2, sizeof *wide) : NULL;
    if (wide) MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, (const char *)text, (int)len, wide, n);
    return wide;
}

// Into the Recycle Bin. Windows asks before something that does not fit there is gone for good.
int32_t blood_host_trash(const uint8_t *path, uint64_t len) {
    wchar_t *wide = widened(path, len);
    if (!wide) return 0;
    for (wchar_t *c = wide; *c; c++) if (*c == L'/') *c = L'\\';
    SHFILEOPSTRUCTW op = {
        .wFunc = FO_DELETE, .pFrom = wide, .fFlags = FOF_ALLOWUNDO | FOF_NOCONFIRMATION | FOF_WANTNUKEWARNING | FOF_NOERRORUI | FOF_SILENT,
    };
    int32_t done = SHFileOperationW(&op) == 0 && !op.fAnyOperationsAborted && GetFileAttributesW(wide) == INVALID_FILE_ATTRIBUTES;
    free(wide);
    return done;
}

// The numbers of `refusal` in credentials.blood.
enum { NOT_FOUND = 1, MISSING, DENIED, TOO_LONG, FAILED };

static int32_t refusal(void) {
    switch (GetLastError()) {
    case ERROR_NOT_FOUND: return NOT_FOUND;
    case ERROR_NO_SUCH_LOGON_SESSION: return MISSING;
    case ERROR_ACCESS_DENIED: return DENIED;
    default: return FAILED;
    }
}

int32_t blood_host_keep_credential(const uint8_t *name, uint64_t name_len, const uint8_t *secret, uint64_t len) {
    if (len > CRED_MAX_CREDENTIAL_BLOB_SIZE) return TOO_LONG;
    wchar_t *wide = widened(name, name_len);
    if (!wide) return FAILED;
    CREDENTIALW entry = {
        .Type = CRED_TYPE_GENERIC, .TargetName = wide, .CredentialBlobSize = (DWORD)len, .CredentialBlob = (BYTE *)secret,
        .Persist = CRED_PERSIST_LOCAL_MACHINE,
    };
    int32_t why = CredWriteW(&entry, 0) ? 0 : refusal();
    free(wide);
    return why;
}

// How long it is, or a number below zero that says why there is none.
int64_t blood_host_credential(const uint8_t *name, uint64_t name_len, uint8_t *out, uint64_t room) {
    wchar_t *wide = widened(name, name_len);
    if (!wide) return -FAILED;
    CREDENTIALW *entry = NULL;
    int64_t len = CredReadW(wide, CRED_TYPE_GENERIC, 0, &entry) ? 0 : -refusal();
    free(wide);
    if (!entry) return len;
    len = entry->CredentialBlobSize <= room ? (int64_t)entry->CredentialBlobSize : -FAILED;
    if (len > 0) memcpy(out, entry->CredentialBlob, (size_t)len);
    SecureZeroMemory(entry->CredentialBlob, entry->CredentialBlobSize);
    CredFree(entry);
    return len;
}

int32_t blood_host_forget_credential(const uint8_t *name, uint64_t name_len) {
    wchar_t *wide = widened(name, name_len);
    if (!wide) return FAILED;
    int32_t why = CredDeleteW(wide, CRED_TYPE_GENERIC, 0) ? 0 : refusal();
    free(wide);
    return why;
}
