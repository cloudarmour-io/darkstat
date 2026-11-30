#ifndef DARKSTAT_HTTP_POLICY_H
#define DARKSTAT_HTTP_POLICY_H

#include <stdint.h>
#include <string.h>
#include <sys/select.h>

static inline int http_fd_is_selectable(int fd)
{
   return fd >= 0 && fd < FD_SETSIZE;
}

static inline int http_connection_is_allowed(int fd, unsigned int active,
                                              unsigned int maximum)
{
   return http_fd_is_selectable(fd) && active < maximum;
}

static inline int http_request_deadline_expired(int64_t now, int64_t accepted,
                                                 int64_t timeout)
{
   return now >= accepted && now - accepted >= timeout;
}

static inline int http_path_equals(const char *path, const char *expected)
{
   return strcmp(path, expected) == 0;
}

#endif
