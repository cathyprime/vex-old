module vex.types.piece_table.append_array;
import vex.os.mem;

immutable size_t append_array_page_size;
immutable size_t append_array_reserve_size;
immutable size_t append_array_commit_size;

size_t align_up_pow2(ulong n, ulong p) @nogc nothrow pure
{
    return (n + (p - 1)) & ~(p - 1);
}

shared static this()
{
    append_array_page_size = plat_get_pagesize();
    append_array_reserve_size = align_up_pow2(1 << 30, append_array_page_size);
    append_array_commit_size = align_up_pow2(4 << 10, append_array_page_size);
}

version(unittest) {
    import unit_threaded;

    @("align_up_pow2: 0 aligned to any power of two is 0")
    unittest {
        align_up_pow2(0, 4096).should == 0;
        align_up_pow2(0, 4).should == 0;
    }

    @("align_up_pow2: already-aligned value is unchanged")
    unittest {
        align_up_pow2(4096, 4096).should == 4096;
        align_up_pow2(8192, 4096).should == 8192;
        align_up_pow2(4, 4).should == 4;
    }

    @("align_up_pow2: unaligned value rounds up to next multiple")
    unittest {
        align_up_pow2(1, 4096).should == 4096;
        align_up_pow2(4097, 4096).should == 8192;
        align_up_pow2(3, 4).should == 4;
        align_up_pow2(5, 4).should == 8;
    }
}

struct Append_Array {
    alias Self = typeof(this);
    @nogc nothrow:
    @disable this(ref Self);

    @property size_t length() const => pos - Self.sizeof;
    @property const(char)[] data() const => (cast(char*) &this)[Self.sizeof .. pos];

    Self* clone() const
    {
        Self* fresh = Self.create();
        *fresh ~= this.data();
        return fresh;
    }

    size_t opDollar(size_t pos)() => length;

    void push(const(char)[] s) => this ~= s;
    void opOpAssign(string op)(const(char)[] s) if (op == "~")
    {
        if (!ensure_fits(s.length)) assert(0);
        (cast(char*) &this)[pos .. pos + s.length] = s[];
        pos += s.length;
    }

    void push(char c) => this ~= c;
    void opOpAssign(string op)(char c) if (op == "~")
    {
        if (!ensure_fits(1)) assert(0);
        (cast(char*) &this)[pos] = c;
        pos += 1;
    }

    bool destroy() => plat_mem_release(&this, reserve_size);

    static Self* create()
    {
        Self* array = cast(Self*) plat_mem_reserve(reserve_size);
        if (array is null) return null;

        if (!plat_mem_commit(array, commit_size)) {
            plat_mem_release(array, commit_size);
            return null;
        }

        array.pos = Self.sizeof;
        array.commit_pos = commit_size;

        return array;
    }

    private:

    @property static size_t reserve_size() => append_array_reserve_size;
    @property static size_t commit_size() => append_array_commit_size;

    bool ensure_fits(size_t required_free)
    {
        size_t new_pos = pos + required_free;
        if (new_pos > reserve_size) return false;

        if (new_pos > commit_pos) {
            size_t new_commit_pos = new_pos;
            new_commit_pos += commit_size - 1;
            new_commit_pos -= new_commit_pos % commit_size;
            new_commit_pos = new_commit_pos < reserve_size
                ? new_commit_pos
                : reserve_size;

            ubyte* mem = cast(ubyte*) &this + commit_pos;
            size_t new_size = new_commit_pos - commit_pos;

            if (!plat_mem_commit(mem, new_size)) return false;

            commit_pos = new_commit_pos;
        }

        return true;
    }

    size_t pos;
    size_t commit_pos;
}

version(unittest):
import unit_threaded;
Append_Array* g_array;

@Setup void setup()
{
    g_array = cast(Append_Array*) plat_mem_reserve(append_array_reserve_size);
    if (g_array is null) return;

    if (!plat_mem_commit(g_array, append_array_commit_size)) {
        g_array = null; return;
    }

    g_array.pos = Append_Array.sizeof;
    g_array.commit_pos = append_array_commit_size;
}

@Shutdown void shutdown()
{
    if (g_array !is null)
        plat_mem_release(g_array, append_array_reserve_size);
}

@("length")
unittest {
    *g_array ~= "hello";
    g_array.length.should == 5;
}

@("Append_Array.create returns non-null")
unittest {
    auto arr = Append_Array.create();
    arr.should.not == null;
    arr.destroy();
}

@("Append_Array pos starts after the struct header")
unittest {
    g_array.pos.should == Append_Array.sizeof;
}

@("Append_Array commit_pos equals commit_size initially")
unittest {
    g_array.commit_pos.should == g_array.commit_size;
}

@("ensure_fits(0) succeeds without changing commit_pos")
unittest {
    size_t before = g_array.commit_pos;
    g_array.ensure_fits(0).should == true;
    g_array.commit_pos.should == before;
}

@("ensure_fits with small request succeeds without extending commit")
unittest {
    size_t before = g_array.commit_pos;
    g_array.ensure_fits(16).should == true;
    g_array.commit_pos.should == before;
}

@("ensure_fits extending beyond commit_pos commits more pages")
unittest {
    size_t free = g_array.commit_pos - g_array.pos;
    size_t before = g_array.commit_pos;
    g_array.ensure_fits(free + 1).should == true;
    (g_array.commit_pos > before).should == true;
}

@("ensure_fits requesting more than available reserve fails")
unittest {
    g_array.ensure_fits(g_array.reserve_size).should == false;
}

@("append char[] advances pos by length")
unittest {
    size_t before = g_array.pos;
    *g_array ~= "hello";
    g_array.pos.should == before + 5;
}

@("append char[] stores correct bytes")
unittest {
    *g_array ~= "hello";
    g_array.data.should == "hello";
}

@("append char advances pos by 1")
unittest {
    size_t before = g_array.pos;
    *g_array ~= 'x';
    g_array.pos.should == before + 1;
}

@("append char stores correct byte")
unittest {
    *g_array ~= 'x';
    g_array.data.should == "x";
}

@("append char[] then char produces correct data")
unittest {
    *g_array ~= "hi";
    *g_array ~= '!';
    g_array.data.should == "hi!";
}

@("disallowed copying")
unittest {
    static assert(!__traits(compiles, { Append_Array copy = *g_array; }));
}

@("clone correcly copied")
unittest {
    *g_array ~= "Hello, World!";

    auto clone = g_array.clone();
    scope(exit) clone.destroy();

    if (g_array !is null)
        plat_mem_release(g_array, append_array_reserve_size);

    g_array = null;

    clone.data.should == "Hello, World!";
}
