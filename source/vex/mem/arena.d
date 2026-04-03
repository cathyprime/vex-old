module vex.mem.arena;


import core.stdc.string : memset;
import vex.os.mem;

enum ulong ARENA_ALIGN    = real.alignof;
enum ulong ARENA_BASE_POS = Mem_Arena.sizeof;

ulong align_up_pow2(ulong n, ulong p) @nogc nothrow pure { return (n + (p - 1)) & ~(p - 1); }

struct Mem_Arena {
    @nogc nothrow:
private:
    ulong m_reserve_size;
    ulong m_commit_size;
    ulong m_pos;
    ulong m_commit_pos;

public:
    static Mem_Arena* create(ulong reserve_size, ulong commit_size)
    {
        uint pagesize = plat_get_pagesize();

        reserve_size = align_up_pow2(reserve_size, pagesize);
        commit_size  = align_up_pow2(commit_size,  pagesize);

        Mem_Arena* arena = cast(Mem_Arena*) plat_mem_reserve(reserve_size);
        if (arena is null) return null;

        if (!plat_mem_commit(arena, commit_size)) return null;

        arena.m_reserve_size = reserve_size;
        arena.m_commit_size  = commit_size;
        arena.m_pos          = ARENA_BASE_POS;
        arena.m_commit_pos   = commit_size;

        return arena;
    }

    void* alloc(ulong size)
    {
        ulong pos_aligned = align_up_pow2(m_pos, ARENA_ALIGN);
        ulong new_pos     = pos_aligned + size;

        if (new_pos > m_reserve_size) return null;

        if (new_pos > m_commit_pos) {
            ulong new_commit_pos  = new_pos;
            new_commit_pos       += m_commit_size - 1;
            new_commit_pos       -= new_commit_pos % m_commit_size;
            new_commit_pos        = new_commit_pos < m_reserve_size
                                    ? new_commit_pos : m_reserve_size;

            ubyte* mem        = cast(ubyte*) &this + m_commit_pos;
            ulong commit_size = new_commit_pos - m_commit_pos;

            if (!plat_mem_commit(mem, commit_size)) return null;

            m_commit_pos = new_commit_pos;
        }

        m_pos = new_pos;
        return cast(ubyte*) &this + pos_aligned;
    }

    void free(void* ptr, size_t size) { }

    void clear() { m_pos = ARENA_BASE_POS; }

    void destroy() { plat_mem_release(&this, m_reserve_size); }

    T* allocate(T)(size_t count = 1)
    {
        return cast(T*) alloc(count * T.sizeof);
    }
}

version(Have_unit_threaded) import unit_threaded;

@("is_allocator!Mem_Arena passes")
unittest {
    import vex.mem : is_allocator;
    static assert(is_allocator!Mem_Arena);
}

@("struct missing alloc fails is_allocator")
unittest {
    import vex.mem : is_allocator;
    struct No_Alloc { void free(void*, size_t) @nogc nothrow {} }
    static assert(!is_allocator!No_Alloc);
}

@("struct missing free fails is_allocator")
unittest {
    import vex.mem : is_allocator;
    struct No_Free { void* alloc(ulong) @nogc nothrow { return null; } }
    static assert(!is_allocator!No_Free);
}

version(Have_unit_threaded) {
    Mem_Arena* g_arena;

    @Setup
    void setup()
    {
        g_arena = Mem_Arena.create(1024 * 1024, 4096);
    }

    @Shutdown
    void shutdown()
    {
        if (g_arena !is null)
            g_arena.destroy();
    }

    @("create returns non-null with pos == Mem_Arena.sizeof")
    unittest {
        assert(g_arena !is null);
        assert(g_arena.m_pos == Mem_Arena.sizeof);
    }

    @("allocate!ulong returns aligned writable pointer")
    unittest {
        ulong* p = g_arena.allocate!ulong();
        assert(p !is null);
        assert((cast(ulong) p) % ulong.alignof == 0);
        *p = 0xDEADBEEF;
        assert(*p == 0xDEADBEEF);
    }

    @("sequential allocations return non-overlapping pointers")
    unittest {
        ulong* p1 = g_arena.allocate!ulong();
        ulong* p2 = g_arena.allocate!ulong();
        assert(p1 !is null && p2 !is null);
        assert(p1 != p2);
    }

    @("allocation past reserve_size returns null")
    unittest {
        auto small = Mem_Arena.create(4096, 4096);
        assert(small.alloc(4096 * 2) is null);
        small.destroy();
    }

    @("clear resets pos; next alloc returns same address as first")
    unittest {
        void* p1 = g_arena.alloc(64);
        g_arena.clear();
        void* p2 = g_arena.alloc(64);
        assert(p1 == p2);
    }

    @("destroy completes without error")
    unittest {
        g_arena.destroy();
        g_arena = null;
    }
}
