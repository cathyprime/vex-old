module;
#include <prelude.hh>
#include <print>
export module vex.utils;

export namespace vex::utils {
    int codepoint_to_str(unsigned int utf, char *out)
    {
        if (!out) return 0;

        if (utf <= 0x7F) {
            // Plain ASCII
            out[0] = (char) utf;
            out[1] = 0;
            return 1;
        }

        if (utf <= 0x07FF) {
            // 2-byte ubufnicode
            out[0] = (char) (((utf >> 6) & 0x1F) | 0xC0);
            out[1] = (char) (((utf >> 0) & 0x3F) | 0x80);
            out[2] = 0;
            return 2;
        }

        if (utf <= 0xFFFF) {
            // 3-byte unicode
            out[0] = (char) (((utf >> 12) & 0x0F) | 0xE0);
            out[1] = (char) (((utf >>  6) & 0x3F) | 0x80);
            out[2] = (char) (((utf >>  0) & 0x3F) | 0x80);
            out[3] = 0;
            return 3;
        }

        if (utf <= 0x10FFFF) {
            // 4-byte unicode
            out[0] = (char) (((utf >> 18) & 0x07) | 0xF0);
            out[1] = (char) (((utf >> 12) & 0x3F) | 0x80);
            out[2] = (char) (((utf >>  6) & 0x3F) | 0x80);
            out[3] = (char) (((utf >>  0) & 0x3F) | 0x80);
            out[4] = 0;
            return 4;
        }

        // error - use replacement character
        out[0] = (char) 0xEF;
        out[1] = (char) 0xBF;
        out[2] = (char) 0xBD;
        out[3] = 0;
        return 0;
    }

    void print_emacs_key(unsigned int codepoint, int mods)
    {
        if (mods & GLFW_MOD_CONTROL) std::print("C-");
        if (mods & GLFW_MOD_ALT) std::print("M-");
        if (mods & GLFW_MOD_SUPER) std::print("s-");

        char buf[5];
        assert(codepoint_to_str(codepoint, buf) != 0);
        std::println("{}", buf);
    }
}
