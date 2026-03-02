module;
#include <cstddef>
#include <algorithm>
export module vex.arena;

import vex.base;
import vex.os;

export namespace vex::mem {
    struct Arena {
        static Arena *create(usize commit_size, usize reserve_size);
        void *push(u64 size);
        void clear();

        template<typename T>
        T *allocate(usize count = 1) { return push(count * sizeof(T)); }

        void operator delete(void *ptr) noexcept;
    private:
        u64 m_reserve_size;
        u64 m_commit_size;

        u64 m_pos;
        u64 m_commit_pos;
    };
}

template<typename T, typename Y>
constexpr auto align_up_pow2(T n, Y p)
{
    return ((u64)(n) + ((u64)(p) - 1)) & (~((u64)(p) - 1));
}

constexpr auto ARENA_BASE_POS = sizeof(vex::mem::Arena);
constexpr auto ARENA_ALIGN = alignof(std::max_align_t);

using Arena = vex::mem::Arena;

Arena *Arena::create(u64 reserve_size, u64 commit_size)
{
    u32 pagesize = vex::os::memory::pagesize();

    reserve_size = align_up_pow2(reserve_size, pagesize);
    commit_size = align_up_pow2(commit_size, pagesize);

    Arena *arena = reinterpret_cast<Arena*>(vex::os::memory::reserve(reserve_size));

    if (!vex::os::memory::commit(arena, commit_size)) {
        return nullptr;
    }

    arena->m_reserve_size = reserve_size;
    arena->m_commit_size = commit_size;
    arena->m_pos = ARENA_BASE_POS;
    arena->m_commit_pos = commit_size;

    return arena;
}

void *Arena::push(u64 size)
{
    u64 pos_aligned = align_up_pow2(this->m_pos, ARENA_ALIGN);
    u64 new_pos = pos_aligned + size;

    if (new_pos > this->m_reserve_size) { return NULL; }

    if (new_pos > this->m_commit_pos) {
        u64 new_commit_pos = new_pos;
        new_commit_pos += this->m_commit_size - 1;
        new_commit_pos -= new_commit_pos % this->m_commit_size;
        new_commit_pos = std::min(new_commit_pos, this->m_reserve_size);

        u8* mem = (u8*)this + this->m_commit_pos;
        u64 commit_size = new_commit_pos - this->m_commit_pos;

        if (!vex::os::memory::commit(mem, commit_size)) {
            return NULL;
        }

        this->m_commit_pos = new_commit_pos;
    }

    this->m_pos = new_pos;

    u8* out = (u8*)this + pos_aligned;

    return out;
}

void Arena::operator delete(void *ptr) noexcept
{
    Arena *arena = reinterpret_cast<Arena*>(ptr);
    vex::os::memory::release(ptr, arena->m_reserve_size);
}
