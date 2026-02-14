module;
#include <print>
#include <GLFW/glfw3.h>
export module vex.input;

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

constexpr const char *get_keycode_name(vex::input::Key keycode)
{
    const char *buffer;
    switch (static_cast<u16>(keycode)) {
        #define X(label, name) case GLFW_KEY_##label: buffer = #name; break;
        #include "key_mapping.txt"
        #undef X
        default: buffer = "";
    }

    return buffer;
}

static bool altgr_state = false;

vex::KeyMod glfw_mod_to_vex(s32 mods)
{
    vex::KeyMod vex_mod = vex::KeyMod::None;
    if (mods & GLFW_MOD_SHIFT)   vex_mod |= vex::KeyMod::Shift;
    if (mods & GLFW_MOD_CONTROL) vex_mod |= vex::KeyMod::Ctrl;
    if (mods & GLFW_MOD_ALT)     vex_mod |= vex::KeyMod::Alt;
    if (mods & GLFW_MOD_SUPER)   vex_mod |= vex::KeyMod::Super;
    if (altgr_state)             vex_mod |= vex::KeyMod::AltGr;
    return vex_mod;
}

void vex::input::init(GLFWwindow *window)
{
    glfwSetKeyCallback(window, +[](GLFWwindow*, s32 key, s32 scancode, s32 action, s32 mods) -> void {
        if (key == GLFW_KEY_RIGHT_ALT) {
            altgr_state = action == GLFW_PRESS;
            return;
        }

        if (action == GLFW_RELEASE) return;
        if (key < 0) return;
        switch (key) {
            case GLFW_KEY_CAPS_LOCK:
            case GLFW_KEY_SCROLL_LOCK:
            case GLFW_KEY_LEFT_SHIFT:
            case GLFW_KEY_LEFT_CONTROL:
            case GLFW_KEY_LEFT_ALT:
            case GLFW_KEY_LEFT_SUPER:
            case GLFW_KEY_RIGHT_SHIFT:
            case GLFW_KEY_RIGHT_CONTROL:
            case GLFW_KEY_RIGHT_ALT:
            case GLFW_KEY_RIGHT_SUPER:
            case GLFW_KEY_MENU:
                return;
            default: break;
        }

        vex::input::Keycode kc {};
        vex::KeyMod vex_mods = glfw_mod_to_vex(mods);
        kc.codepoint = vex::os::translate_key(scancode, vex_mods);
        vex_mods &= ~(KeyMod::Shift | KeyMod::AltGr);
        kc.mods = vex_mods;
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
