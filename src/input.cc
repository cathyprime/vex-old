module;
#include <print>
#include <variant>
#include <GLFW/glfw3.h>
export module vex.input;

import vex.types;
import vex.fixed_string;
import vex.utils;
import vex.fatal;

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
        Variant<u32, Key> codepoint{};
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
    mods &= ~(GLFW_MOD_CAPS_LOCK | GLFW_MOD_NUM_LOCK);
    vex::KeyMod vex_mod = static_cast<vex::KeyMod>(mods);
    if (altgr_state) vex_mod |= vex::KeyMod::AltGr;
    return vex_mod;
}

void vex::input::init(GLFWwindow *window)
{
    glfwSetCharModsCallback(window, +[](GLFWwindow*, u32 codepoint, s32 mods) -> void {
        vex::input::Keycode kc {};
        kc.codepoint = codepoint;
        kc.mods = glfw_mod_to_vex(mods);
        kc.print();
    });
    glfwSetKeyCallback(window, +[](GLFWwindow*, s32 key, s32 scancode, s32 action, s32 mods) -> void {
        (void) scancode;
        if (key == GLFW_KEY_RIGHT_ALT) {
            altgr_state = action == GLFW_PRESS;
            std::println("altgr: {}", altgr_state);
            return;
        }
        if (action == GLFW_RELEASE) return;

        if (key < 0) return;

        vex::input::Keycode kc {};
        switch (key) {
            #define X(label, name) case GLFW_KEY_##label: kc.codepoint = static_cast<vex::input::Key>(key); break;
            #include "key_mapping.txt"
            #undef X
            default: return;
        }
        kc.mods = glfw_mod_to_vex(mods);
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
    KeycodeStr buffer;

    if (has(mods, vex::KeyMod::Ctrl))  buffer.push("C-");
    if (has(mods, vex::KeyMod::Alt))   buffer.push("M-");
    if (has(mods, vex::KeyMod::Super)) buffer.push("s-");

    std::visit(vex::lambda_overload {
        [&](const u32 &codepoint) -> void {
            usize size = vex::utils::codepoint_to_str(codepoint, buffer.data_mut() + buffer.size());
            buffer.size_mut() += size;
        },
        [&](const vex::input::Key &keycode) -> void {
            buffer.push(get_keycode_name(keycode));
        }
    }, codepoint);

    return buffer;
}

void vex::input::Keycode::print() const
{
    auto repr = str();
    if (repr.size() != 0) std::println("{}", str().cstr());
}
