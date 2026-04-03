module vex.os.memory;

@nogc nothrow:
version(linux):

import core.sys.posix.sys.mman;
import core.sys.posix.unistd : sysconf, _SC_PAGESIZE;

enum MAP_ANONYMOUS = 0x20;
enum MADV_DONTNEED = 4;
extern(C) int madvise(void*, size_t, int);

uint plat_get_pagesize()
{
    return cast(uint) sysconf(_SC_PAGESIZE);
}

void* plat_mem_reserve(ulong size)
{
    void* p = mmap(null, size, PROT_NONE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    return p == MAP_FAILED ? null : p;
}

bool plat_mem_commit(void* ptr, ulong size)
{
    return mprotect(ptr, size, PROT_READ | PROT_WRITE) == 0;
}

bool plat_mem_decommit(void* ptr, ulong size)
{
    if (mprotect(ptr, size, PROT_NONE) != 0) return false;
    return madvise(ptr, size, MADV_DONTNEED) == 0;
}

bool plat_mem_release(void* ptr, ulong size)
{
    return munmap(ptr, size) == 0;
}

