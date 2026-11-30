#include "http_policy.h"

#include <assert.h>

int main(void)
{
   assert(http_fd_is_selectable(0));
   assert(http_fd_is_selectable(FD_SETSIZE - 1));
   assert(!http_fd_is_selectable(FD_SETSIZE));

   assert(http_connection_is_allowed(10, 127, 128));
   assert(!http_connection_is_allowed(10, 128, 128));
   assert(!http_connection_is_allowed(FD_SETSIZE, 0, 128));

   assert(!http_request_deadline_expired(159, 100, 60));
   assert(http_request_deadline_expired(160, 100, 60));
   assert(!http_request_deadline_expired(99, 100, 60));

   assert(http_path_equals("/json", "/json"));
   assert(!http_path_equals("/jsonp", "/json"));
   assert(!http_path_equals("/metrics-extra", "/metrics"));
   return 0;
}
