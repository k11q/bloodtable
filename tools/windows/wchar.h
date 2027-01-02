// For `ui.desktop`, which wants only this of it. That of Windows has assembly, which Blood refuses in packages (anomalyco/blood#214).
#pragma once
#include <string.h>

static inline const wchar_t *wmemchr(const wchar_t *from, wchar_t wanted, size_t len) {
    for (size_t i = 0; i < len; i++) if (from[i] == wanted) return from + i;
    return NULL;
}
