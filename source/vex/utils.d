module vex.utils;

import std.typecons : nullable, Nullable;

struct Utf8_String {
    char[4] buf;
    ubyte   len;

    const(char)[] opSlice() => buf[0 .. len];
}

Nullable!Utf8_String to_str(dchar utf) @nogc nothrow
{
    Utf8_String s;

    if (utf <= 0x7F) {
        s.buf[0] = cast(char) utf;
        s.len = 1;
    } else if (utf <= 0x07FF) {
        s.buf[0] = cast(char)(0xC0 | (utf >> 6));
        s.buf[1] = cast(char)(0x80 | (utf & 0x3F));
        s.len = 2;
    } else if (utf <= 0xFFFF) {
        s.buf[0] = cast(char)(0xE0 | (utf >> 12));
        s.buf[1] = cast(char)(0x80 | ((utf >> 6) & 0x3F));
        s.buf[2] = cast(char)(0x80 | (utf & 0x3F));
        s.len = 3;
    } else if (utf <= 0x10FFFF) {
        s.buf[0] = cast(char)(0xF0 | (utf >> 18));
        s.buf[1] = cast(char)(0x80 | ((utf >> 12) & 0x3F));
        s.buf[2] = cast(char)(0x80 | ((utf >> 6) & 0x3F));
        s.buf[3] = cast(char)(0x80 | (utf & 0x3F));
        s.len = 4;
    } else {
        return typeof(return).init;
    }

    return nullable(s);
}

noreturn die(const(char)[] msg = "fatal error") @nogc nothrow
{
    version(unittest) {
        assert(0);
    } else {
        import core.stdc.stdio  : fprintf, stderr;
        fprintf(stderr, "%.*s\n", cast(int) msg.length, msg.ptr);
        import core.stdc.stdlib : abort;
        abort();
    }
}

version(unittest) {
    import dtest;

    @Name("ASCII U+0041 encodes to 1 byte")
    unittest {
        auto r = to_str(0x41);
        r.isNull.should == false;
        r.get.len.should == 1;
        r.get[].should == "A";
    }

    @Name("2-byte U+00A9 ©")
    unittest {
        auto r = to_str(0xA9);
        r.isNull.should == false;
        r.get.len.should == 2;
        r.get[].should == "\xC2\xA9";
    }

    @Name("3-byte U+20AC €")
    unittest {
        auto r = to_str(0x20AC);
        r.isNull.should == false;
        r.get.len.should == 3;
        r.get[].should == "\xE2\x82\xAC";
    }

    @Name("4-byte U+1F600 😀")
    unittest {
        auto r = to_str(0x1F600);
        r.isNull.should == false;
        r.get.len.should == 4;
        r.get[].should == "\xF0\x9F\x98\x80";
    }

    @Name("out-of-range U+110000 → null")
    unittest {
        auto r = to_str(cast(dchar) 0x110000);
        r.isNull.should == true;
    }

    @Name("null byte U+0000 → 1-byte sequence")
    unittest {
        auto r = to_str(0);
        r.isNull.should == false;
        r.get.len.should == 1;
        r.get.buf[0].should == 0;
    }
}
