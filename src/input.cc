module;
#include <print>
#include <string>
#include <GLFW/glfw3.h>
export module vex.input;

import vex.base;
import vex.types;
import vex.fixed_string;
import vex.utils;
import vex.fatal;
import vex.os;
import vex.editor;

consteval usize longest_name()
{
    usize sz = 0;
    #define X(ignore, name) sz = std::max(sz, sizeof(#name));
    #include "key_mapping.txt"
    #undef X
    return sz;
}

constexpr usize StrSize = sizeof("C-M-s-") + longest_name();
using KeycodeStr = vex::Fixed_String<StrSize>;

export namespace vex::input {
    enum class Key : u16 {
        #define X(key, ignore) key = GLFW_KEY_##key,
        #include "key_mapping.txt"
        #undef X
    };

    void init(GLFWwindow *window);

    struct Keycode {
        s32 codepoint{};
        vex::KeyMod mods {};

        KeycodeStr str() const;
        void print() const;
        static Keycode from_string(SV view);
    };
}

void vex::input::init(GLFWwindow *window)
{
    vex::os::set_char_mods_callback(window, +[](s32 codepoint, vex::KeyMod mods) -> void {
        if (has(mods, vex::KeyMod::Ctrl)) return;

        auto &ed  = vex::editor::get();
        auto &buf = ed.buffers[ed.active];
        auto &cur = ed.cursors[0];
        auto &line = buf.contents[cur.line];

        if (codepoint == 0x08) {
            // backspace
            if (cur.col > 0) {
                usize pos = cur.col - 1;
                while (pos > 0 && (line[pos] & 0xC0) == 0x80) --pos;
                usize bytes = cur.col - pos;
                line.erase(pos, bytes);
                cur.col = pos;
            } else if (cur.line > 0) {
                // merge with previous line
                auto &prev = buf.contents[cur.line - 1];
                usize new_col = prev.size();
                prev += line;
                buf.contents.erase(buf.contents.begin() + (s64)cur.line);
                cur.line -= 1;
                cur.col = new_col;
            }
        } else if (codepoint == 0x0D) {
            // enter — split line
            std::string tail = line.substr(cur.col);
            line.resize(cur.col);
            buf.contents.insert(buf.contents.begin() + (s64)cur.line + 1, tail);
            cur.line += 1;
            cur.col = 0;
        } else if (codepoint >= 0x20) {
            // printable character
            char tmp[5] = {};
            usize n = (usize)vex::utils::codepoint_to_str((u32)codepoint, tmp);
            line.insert(cur.col, tmp, n);
            cur.col += n;
        }
    });
}

vex::input::Keycode vex::input::Keycode::from_string(SV view)
{
    (void) view;
    return {};
}

KeycodeStr vex::input::Keycode::str() const
{
    KeycodeStr buffer{};

    if (has(mods, vex::KeyMod::Ctrl))  buffer.push("C-");
    if (has(mods, vex::KeyMod::Alt))   buffer.push("M-");
    if (has(mods, vex::KeyMod::Super)) buffer.push("s-");

    usize size = vex::utils::codepoint_to_str(codepoint, buffer.data_mut() + buffer.size());
    buffer.size_mut() += size;
    return buffer;
}

void vex::input::Keycode::print() const
{
    auto repr = str();
    if (repr.size() != 0) std::println("{}", repr.cstr());
}
