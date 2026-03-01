module;
#include <print>
#include <GLFW/glfw3.h>
export module vex.input;

import vex.base;
import vex.types;
import vex.fixed_string;
import vex.utils;
import vex.fatal;
import vex.os;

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
        vex::input::Keycode kc {};
        kc.codepoint = codepoint;
        kc.mods = mods;
        kc.print();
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
