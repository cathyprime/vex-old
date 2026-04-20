module vex.mem;

import vex.mem.arena;

enum bool is_allocator(A) =
    is(typeof(A.init.alloc(ulong.init))                   == void*) &&
    is(typeof(A.init.free(cast(void*) null, size_t.init)) == void);

T* allocate(T, A)(A a, size_t count = 1) @nogc nothrow
    if (is_allocator!A)
{
    return cast(T*) a.alloc(count * T.sizeof);
}

struct Noop_Allocator {
    static assert(is_allocator!Noop_Allocator);
    void* alloc(ulong) @nogc nothrow => null;
    void free(void*, size_t) @nogc nothrow {}
}

struct Allocator {
    void* ctx;
    void* function (void* ctx, ulong size) @nogc nothrow alloc_fn;
    void function (void* ctx, void* ptr)  @nogc nothrow free_fn;

    void* alloc(ulong size) @nogc nothrow => alloc_fn(ctx, size);
    void free(void* ptr) @nogc nothrow => free_fn(ctx, ptr);

    static Allocator from(A)(A* a) @nogc nothrow
        if (is_allocator!A)
    {
        return Allocator(
            ctx: a,
            alloc_fn: (ctx, sz) => (cast(A*) ctx).alloc(sz),
            free_fn: (ctx, ptr) => (cast(A*) ctx).free(ptr, 0)
        );
    }
}
