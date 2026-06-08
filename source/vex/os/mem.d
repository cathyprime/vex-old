module vex.os.mem;

version(unittest) {
    import dtest;
    @Name("get_pagesize returns power of two >= 4096")
    unittest {
        size_t ps = get_pagesize();
        (ps >= 4096).should == true;
        (ps & (ps - 1)).should == 0;
    }

    @Name("Memory tests")
    unittest {
        size_t g_ps = get_pagesize();
        void* g_p = mem_reserve(g_ps);

        subcase("mem_reserve returns non-null", {
            g_p.should.not == null;
        });

        subcase("mem_commit makes memory writable", {
            mem_commit(g_p, g_ps).should == true;
            *(cast(ubyte*) g_p) = 0xAB;
            (*(cast(ubyte*) g_p)).should == 0xAB;
        });

        subcase({
            mixin required!q{mem_commit(g_p, g_ps)};

            subcase("mem_decommit succeeds on committed page", {
                mem_decommit(g_p, g_ps).should == true;
            });

            subcase("mem_release succeeds", {
                mem_release(g_p, g_ps).should == true;
                g_p = null;
            });
        });

        if (g_p !is null)
            mixin required!q{mem_release(g_p, g_ps)};
    }
}

@nogc nothrow:
import core.sys.posix.sys.mman;
import core.sys.posix.unistd : sysconf, _SC_PAGESIZE;

enum MAP_ANONYMOUS = 0x20;
enum MADV_DONTNEED = 4;
extern(C) int madvise(void*, size_t, int);

size_t get_pagesize()
{
    return cast(size_t) sysconf(_SC_PAGESIZE);
}

void* mem_reserve(ulong size)
{
    void* p = mmap(null, size, PROT_NONE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    return p == MAP_FAILED ? null : p;
}

bool mem_commit(void* ptr, ulong size)
{
    return mprotect(ptr, size, PROT_READ | PROT_WRITE) == 0;
}

bool mem_decommit(void* ptr, ulong size)
{
    if (mprotect(ptr, size, PROT_NONE) != 0) return false;
    return madvise(ptr, size, MADV_DONTNEED) == 0;
}

bool mem_release(void* ptr, ulong size)
{
    return munmap(ptr, size) == 0;
}
