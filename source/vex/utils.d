module vex.utils;

struct Utf8_Str {
    char[4] buf;
    ubyte   len;

    const(char)[] opSlice() => buf[0 .. len];
}
