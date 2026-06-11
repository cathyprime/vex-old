module vex.types.dynamic_array;
import vex.os.mem;
import vex.utils;

immutable size_t append_array_page_size;
immutable size_t append_array_reserve_size;
immutable size_t append_array_commit_size;

size_t align_up_pow2(ulong n, ulong p) @nogc nothrow pure
{
    return (n + (p - 1)) & ~(p - 1);
}

shared static this()
{
    append_array_page_size = get_pagesize();
    append_array_reserve_size = align_up_pow2(1 << 30, append_array_page_size);
    append_array_commit_size = align_up_pow2(4 << 10, append_array_page_size);
}

version(unittest) {
    import dtest;

    @Name("align_up_pow2")
    unittest {
        subcase("0 aligned to any power of two is 0", {
            align_up_pow2(0, 4096).should == 0;
            align_up_pow2(0, 4).should == 0;
        });

        subcase("already-aligned value is unchanged", {
            align_up_pow2(4096, 4096).should == 4096;
            align_up_pow2(8192, 4096).should == 8192;
            align_up_pow2(4, 4).should == 4;
        });

        subcase("unaligned value rounds up to next multiple", {
            align_up_pow2(1, 4096).should == 4096;
            align_up_pow2(4097, 4096).should == 8192;
            align_up_pow2(3, 4).should == 4;
            align_up_pow2(5, 4).should == 8;
        });
    }

}

struct Dynamic_Array(T) {
    alias Self = typeof(this);
    @nogc nothrow:
    @disable this(ref Self);

    alias data this;
    @property const(T)[] data() const
    {
        auto base = cast(T*)((cast(ubyte*) &this) + Self.sizeof);
        return base[0 .. (pos - Self.sizeof) / T.sizeof];
    }

    @property T[] mut_data()
    {
        auto base = cast(T*)((cast(ubyte*) &this) + Self.sizeof);
        return base[0 .. (pos - Self.sizeof) / T.sizeof];
    }

    @property void length(size_t n) { pos = Self.sizeof + n * T.sizeof; }
    @property size_t length() const => (pos - Self.sizeof) / T.sizeof;

    Self* clone() const
    {
        Self* fresh = Self.create();
        *fresh ~= this.data();
        return fresh;
    }

    void push(T x) => this ~= x;
    void push(const(T)[] xs) => this ~= xs;

    void opOpAssign(string op)(const(T)[] s) if (op == "~")
    {
        size_t bytes = s.length * T.sizeof;
        ensure_fits(bytes);
        (cast(T*)((cast(ubyte*) &this) + pos))[0 .. s.length] = s[];
        pos += bytes;
    }

    void opOpAssign(string op)(T val) if (op == "~")
    {
        ensure_fits(T.sizeof);
        *(cast(T*)((cast(ubyte*) &this) + pos)) = val;
        pos += T.sizeof;
    }

    bool destroy() => mem_release(&this, reserve_size);

    static Self* create()
    {
        Self* array = cast(Self*) mem_reserve(reserve_size);
        if (array is null) return null;

        if (!mem_commit(array, commit_size)) {
            mem_release(array, commit_size);
            return null;
        }

        array.pos = Self.sizeof;
        array.commit_pos = commit_size;

        return array;
    }

    private:

    @property static size_t reserve_size() => append_array_reserve_size;
    @property static size_t commit_size() => append_array_commit_size;

    void ensure_fits(size_t required_free)
    {
        enum msg = "Memory ran out in Dynamic_Array!" ~ T.stringof ~ ", increase append_array_reserve_size";

        size_t new_pos = pos + required_free;
        if (new_pos > reserve_size) die(msg);

        if (new_pos > commit_pos) {
            size_t new_commit_pos = new_pos;
            new_commit_pos += commit_size - 1;
            new_commit_pos -= new_commit_pos % commit_size;
            new_commit_pos = new_commit_pos < reserve_size
                ? new_commit_pos
                : reserve_size;

            ubyte* mem = cast(ubyte*) &this + commit_pos;
            size_t new_size = new_commit_pos - commit_pos;

            if (!mem_commit(mem, new_size)) die(msg);

            commit_pos = new_commit_pos;
        }
    }

    size_t pos;
    size_t commit_pos;
}

version(unittest):
import dtest;

@Name("Dynamic_Array")
unittest {
    Dynamic_Array!char* g_array;
    g_array = cast(Dynamic_Array!char*) mem_reserve(append_array_reserve_size);
    if (g_array is null) return;

    if (!mem_commit(g_array, append_array_commit_size)) {
        g_array = null; return;
    }

    g_array.pos = Dynamic_Array!char.sizeof;
    g_array.commit_pos = append_array_commit_size;

    subcase("length setter", {
        *g_array ~= "hello";

        subcase("returns correct value", {
            g_array.length.should == 5;
        });

        subcase("reduces length", {
            g_array.length = 3;
            g_array.data.should == "hel";
        });

        subcase("set to zero empties array", {
            g_array.length = 0;
            g_array.data.length.should == 0;
        });

        subcase("pop last", {
            g_array.length = g_array.length - 1;
            g_array.data.length.should == 4;
        });
    });

    subcase("Dynamic_Array!char", {
        subcase("create returns non-null", {
            auto arr = Dynamic_Array!char.create();
            arr.should.not == null;
            arr.destroy();
        });

        subcase("Dynamic_Array!char pos starts after the struct header", {
            g_array.pos.should == Dynamic_Array!char.sizeof;
        });

        subcase("Dynamic_Array!char commit_pos equals commit_size initially", {
            g_array.commit_pos.should == g_array.commit_size;
        });
    });

    subcase("ensure_fits", {
        subcase("(0) succeeds without changing commit_pos", {
            size_t before = g_array.commit_pos;
            g_array.ensure_fits(0);
            g_array.commit_pos.should == before;
        });

        subcase("with small request succeeds without extending commit", {
            size_t before = g_array.commit_pos;
            g_array.ensure_fits(16);
            g_array.commit_pos.should == before;
        });

        subcase("extending beyond commit_pos commits more pages", {
            size_t free = g_array.commit_pos - g_array.pos;
            size_t before = g_array.commit_pos;
            g_array.ensure_fits(free + 1);
            (g_array.commit_pos > before).should == true;
        });

        subcase("requesting more than available reserve dies", {
            g_array.ensure_fits(g_array.reserve_size).throws!Error;
        });
    });

    subcase("append char[]", {
        subcase("advances pos by length", {
            size_t before = g_array.pos;
            *g_array ~= "hello";
            g_array.pos.should == before + 5;
        });

        subcase("stores correct bytes", {
            *g_array ~= "hello";
            g_array.data.should == "hello";
        });

        subcase("advances pos by 1", {
            size_t before = g_array.pos;
            *g_array ~= 'x';
            g_array.pos.should == before + 1;
        });

        subcase("stores correct byte", {
            *g_array ~= 'x';
            g_array.data.should == "x";
        });

        subcase("then char produces correct data", {
            *g_array ~= "hi";
            *g_array ~= '!';
            g_array.data.should == "hi!";
        });
    });

    subcase("disallowed copying", {
        static assert(!__traits(compiles, { Dynamic_Array!char copy = *g_array; }));
    });

    subcase("clone correcly copied", {
        *g_array ~= "Hello, World!";

        auto clone = g_array.clone();
        scope(exit) clone.destroy();

        if (g_array !is null)
            mem_release(g_array, append_array_reserve_size);

        g_array = null;

        clone.data.should == "Hello, World!";
    });

    subcase("alias this", {
        subcase("implicit conversion to slice", {
            *g_array ~= "hello";
            const(char)[] s = *g_array;
            s.should == "hello";
        });

        subcase(".length via slice", {
            *g_array ~= "abc";
            (*g_array).length.should == 3;
        });

        subcase("foreach iteration", {
            *g_array ~= "hi";
            char[] result;
            foreach (c; *g_array)
                result ~= c;
            result.should == "hi";
        });

        subcase("index operator", {
            *g_array ~= "xyz";
            char c0 = (*g_array)[0];
            char c2 = (*g_array)[2];
            c0.should == 'x';
            c2.should == 'z';
        });

        subcase("dollar operator", {
            *g_array ~= "hello";
            char last = (*g_array)[$ - 1];
            last.should == 'o';
        });

        subcase("slice operator", {
            *g_array ~= "hello";
            (*g_array)[1..4].should == "ell";
        });

        subcase("pass as const(char)[] to function", {
            static bool takes_slice(const(char)[] s) { return s == "hey"; }
            *g_array ~= "hey";
            takes_slice(*g_array).should == true;
        });
    });

    if (g_array !is null)
        mem_release(g_array, append_array_reserve_size);
}
