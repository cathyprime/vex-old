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
import vex.registry;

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

    const Keycode &current_keycode();
}

static vex::input::Keycode g_current_keycode;

const vex::input::Keycode &vex::input::current_keycode()
{
    return g_current_keycode;
}

void vex::input::init(GLFWwindow *window)
{
    vex::os::set_char_mods_callback(window, +[](s32 codepoint, vex::KeyMod mods) -> void {
        if (has(mods, vex::KeyMod::Ctrl)) return;

        g_current_keycode = Keycode{
            .codepoint = codepoint,
            .mods = mods
        };
        auto key_str = g_current_keycode.str();

        if (!vex::registry::commands.dispatch(key_str.cstr()) && codepoint >= 0x20) {
            auto *cmd = vex::registry::commands.find("self-insert");
            if (cmd) cmd->run();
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

    switch (codepoint) {
        case 0x08: buffer.push("<bs>");  break;
        case 0x09: buffer.push("<tab>"); break;
        case 0x0D: buffer.push("<ret>"); break;
        case 0x1B: buffer.push("<esc>"); break;
        case 0x20: buffer.push("<spc>"); break;
        default:
            usize size = vex::utils::codepoint_to_str(codepoint, buffer.data_mut() + buffer.size());
            buffer.size_mut() += size;
            break;
    }
    return buffer;
}

void vex::input::Keycode::print() const
{
    auto repr = str();
    if (repr.size() != 0) std::println("{}", repr.cstr());
}
