module vex.mem;

import vex.mem.arena;

enum bool is_allocator(A) =
    is(typeof(A.init.alloc(ulong.init))                   == void*) &&
    is(typeof(A.init.free(cast(void*) null, size_t.init)) == void);
