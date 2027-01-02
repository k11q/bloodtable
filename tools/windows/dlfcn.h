// What `sqlite` and `duckdb` use of Unix, for as long as those packages do not know Windows.
#pragma once
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
// A right in Windows, and a name of its own in `duckdb`.
#undef DELETE
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>

#define RTLD_NOW 0
#define RTLD_LOCAL 0
#define S_ISREG(mode) (((mode) & _S_IFMT) == _S_IFREG)
#define CLOCK_MONOTONIC 1

static inline void *dlopen(const char *path, int flags) {
    (void)flags;
    char full[1024];
    // Only from here, and not from the folder that the app was started in.
    if (!GetFullPathNameA(path, sizeof full, full, NULL)) return NULL;
    return LoadLibraryExA(full, NULL, LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32);
}

static inline void *dlsym(void *lib, const char *name) { return (void *)GetProcAddress((HMODULE)lib, name); }
static inline int dlclose(void *lib) { return !FreeLibrary((HMODULE)lib); }

static inline const char *dlerror(void) {
    static _Thread_local char text[64];
    snprintf(text, sizeof text, "Windows cannot load it, with the error %lu.", GetLastError());
    return text;
}

static inline void *memmem(const void *in, size_t in_len, const void *what, size_t len) {
    for (size_t i = 0; len <= in_len && i <= in_len - len; i++)
        if (memcmp((const char *)in + i, what, len) == 0) return (char *)in + i;
    return NULL;
}

static inline int clock_gettime(int which, struct timespec *out) {
    (void)which;
    LARGE_INTEGER now, each;
    QueryPerformanceCounter(&now);
    QueryPerformanceFrequency(&each);
    out->tv_sec = now.QuadPart / each.QuadPart;
    out->tv_nsec = (long)(now.QuadPart % each.QuadPart * 1000000000 / each.QuadPart);
    return 0;
}

static inline int nanosleep(const struct timespec *wanted, struct timespec *left) {
    (void)left;
    Sleep((DWORD)(wanted->tv_sec * 1000 + (wanted->tv_nsec + 999999) / 1000000));
    return 0;
}

static inline int asprintf(char **out, const char *format, ...) {
    va_list all;
    va_start(all, format);
    int len = _vscprintf(format, all);
    va_end(all);
    *out = len < 0 ? NULL : malloc((size_t)len + 1);
    if (*out == NULL) return -1;
    va_start(all, format);
    vsnprintf(*out, (size_t)len + 1, format, all);
    va_end(all);
    return len;
}
