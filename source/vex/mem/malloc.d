module vex.mem.malloc;
import vex.mem;

struct Malloc_Allocator {
    static assert(is_allocator!Malloc_Allocator);
    import core.stdc.stdlib : malloc, free;

    void* alloc(ulong size) @nogc nothrow => malloc(size);
    void free(void* ptr, size_t) @nogc nothrow => free(ptr);
}
