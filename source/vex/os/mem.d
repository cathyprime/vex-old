module vex.os.mem;

version(unittest) import unit_threaded;

@("plat_get_pagesize returns power of two >= 4096")
unittest {
    size_t ps = plat_get_pagesize();
    (ps >= 4096).should == true;
    (ps & (ps - 1)).should == 0;
}

version(unittest) {
    size_t g_ps;
    void* g_p;

    @Setup
    void setup()
    {
        g_ps = plat_get_pagesize();
        g_p  = plat_mem_reserve(g_ps);
    }

    @Shutdown
    void shutdown()
    {
        if (g_p !is null)
            plat_mem_release(g_p, g_ps);
    }

    @("plat_mem_reserve returns non-null")
    unittest {
        g_p.should.not == null;
    }

    @("plat_mem_commit makes memory writable")
    unittest {
        plat_mem_commit(g_p, g_ps).should == true;
        *(cast(ubyte*) g_p) = 0xAB;
        (*(cast(ubyte*) g_p)).should == 0xAB;
    }

    @("plat_mem_decommit succeeds on committed page")
    unittest {
        plat_mem_commit(g_p, g_ps);
        plat_mem_decommit(g_p, g_ps).should == true;
    }

    @("plat_mem_release succeeds")
    unittest {
        plat_mem_commit(g_p, g_ps);
        plat_mem_release(g_p, g_ps).should == true;
        g_p = null;
    }
}

@nogc nothrow:
import core.sys.posix.sys.mman;
import core.sys.posix.unistd : sysconf, _SC_PAGESIZE;

enum MAP_ANONYMOUS = 0x20;
enum MADV_DONTNEED = 4;
extern(C) int madvise(void*, size_t, int);

size_t plat_get_pagesize()
{
    return cast(size_t) sysconf(_SC_PAGESIZE);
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
