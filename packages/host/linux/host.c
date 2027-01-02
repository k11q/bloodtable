// The system calls that Blood's library does not have. What host.m does with AppKit is missing on Linux, or is in Blood.
#define _GNU_SOURCE
#include <dlfcn.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <unistd.h>

static int g_pipe[2] = {-1, -1};

int32_t blood_host_fd(void) {
    if (g_pipe[0] < 0) (void)!pipe2(g_pipe, O_NONBLOCK | O_CLOEXEC);
    return g_pipe[0];
}

// From any thread. Before there is a pipe, or once it is full, nobody needs it.
void blood_host_wake(void) {
    uint32_t none = 0;
    (void)!write(g_pipe[1], &none, sizeof none);
}

uint32_t blood_host_take(void) {
    uint32_t id = 0;
    return read(g_pipe[0], &id, sizeof id) == (ssize_t)sizeof id ? id : 0;
}

int32_t blood_host_foreground(int32_t fd) { return tcgetpgrp(fd); }

void blood_host_alone(void) { umask(077); }

void blood_host_end_after(uint32_t seconds) { alarm(seconds); }

void blood_host_no_wayland(void) { unsetenv("WAYLAND_DISPLAY"); }

static int32_t g_quits;

struct xkb_state;
int xkb_state_mod_name_is_active(struct xkb_state *state, const char *name, int type);

// In the place of xkbcommon's function, which `ui` asks once a key is pressed. `ui` sends the same for the button of a window and for Control-Q, but the key
// is for the whole app.
uint32_t xkb_state_key_get_one_sym(struct xkb_state *state, uint32_t key) {
    static uint32_t (*real)(struct xkb_state *, uint32_t);
    if (!real) real = (uint32_t (*)(struct xkb_state *, uint32_t))dlsym(RTLD_NEXT, "xkb_state_key_get_one_sym");
    uint32_t sym = real ? real(state, key) : 0;
    // 8 is for what is in effect, as `ui` asks.
    g_quits = (sym == 'q' || sym == 'Q') && xkb_state_mod_name_is_active(state, "Control", 8) > 0 && xkb_state_mod_name_is_active(state, "Mod4", 8) <= 0;
    return sym;
}

int32_t blood_host_closing(void) {
    int32_t quits = g_quits;
    g_quits = 0;
    return !quits;
}
