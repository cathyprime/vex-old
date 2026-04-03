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
    static Mem_Arena* create(ulong reserve_size, ulong commit_size) {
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

    void* alloc(ulong size) {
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

    T* allocate(T)(size_t count = 1) {
        return cast(T*) alloc(count * T.sizeof);
    }
}
