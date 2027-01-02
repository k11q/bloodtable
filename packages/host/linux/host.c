// The system calls that Blood's library does not have. What host.m does with AppKit is missing on Linux, or is in Blood.
#define _GNU_SOURCE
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
