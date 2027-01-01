/*
 * glibc-2.28 compatibility shims for the statically linked Debian 12
 * libstdc++ (built against glibc 2.36): pthread_*_clock* functions that
 * only exist since glibc 2.30.
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
#define _GNU_SOURCE
#include <pthread.h>
#include <stdint.h>
#include <time.h>

static void to_realtime(clockid_t clk, const struct timespec *abs,
                        struct timespec *out)
{
    if (clk == CLOCK_REALTIME) {
        *out = *abs;
        return;
    }
    struct timespec mono, real;
    clock_gettime(CLOCK_MONOTONIC, &mono);
    clock_gettime(CLOCK_REALTIME, &real);
    int64_t delta = (int64_t)(abs->tv_sec - mono.tv_sec) * 1000000000LL +
                    (int64_t)(abs->tv_nsec - mono.tv_nsec);
    int64_t ns = (int64_t)real.tv_sec * 1000000000LL + real.tv_nsec + delta;
    out->tv_sec = (time_t)(ns / 1000000000LL);
    out->tv_nsec = (long)(ns % 1000000000LL);
    if (out->tv_nsec < 0) {
        out->tv_nsec += 1000000000L;
        out->tv_sec -= 1;
    }
}

#define HIDDEN __attribute__((visibility("hidden")))

HIDDEN int pthread_cond_clockwait(pthread_cond_t *cond, pthread_mutex_t *mutex,
                                  clockid_t clk, const struct timespec *abs)
{
    struct timespec rt;
    to_realtime(clk, abs, &rt);
    return pthread_cond_timedwait(cond, mutex, &rt);
}

HIDDEN int pthread_mutex_clocklock(pthread_mutex_t *mutex, clockid_t clk,
                                   const struct timespec *abs)
{
    struct timespec rt;
    to_realtime(clk, abs, &rt);
    return pthread_mutex_timedlock(mutex, &rt);
}

HIDDEN int pthread_rwlock_clockrdlock(pthread_rwlock_t *rwlock, clockid_t clk,
                                      const struct timespec *abs)
{
    struct timespec rt;
    to_realtime(clk, abs, &rt);
    return pthread_rwlock_timedrdlock(rwlock, &rt);
}

HIDDEN int pthread_rwlock_clockwrlock(pthread_rwlock_t *rwlock, clockid_t clk,
                                      const struct timespec *abs)
{
    struct timespec rt;
    to_realtime(clk, abs, &rt);
    return pthread_rwlock_timedwrlock(rwlock, &rt);
}
