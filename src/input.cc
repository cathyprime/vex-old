module;
#include <prelude.hh>
export module vex.input;

import vex.types;
import vex.utils;
import vex.fatal;

consteval usize longest_name()
{
    usize sz = 0;
    #define X(ugh, name) sz = std::max(sz, sizeof(#name));
    #include "key_mapping.txt"
    #undef X
    return sz;
}

constexpr usize StrSize = sizeof("C-M-s-") + longest_name();
using KeycodeStr = vex::Fixed_String<StrSize>;

export namespace vex::input {
    enum class Key : u16 {
        #define X(key) key = GLFW_KEY_##key,
        #include "special_keys.txt"
        #undef X
    };

    void init(GLFWwindow *window);

    struct Keycode {
        Variant<u32, Key> codepoint{};
        s32 mods {};

        KeycodeStr str() const;
        void print() const;
        static Keycode from_string(SV view);
    };
}

constexpr vex::input::Key valid_keys[] = {
#define X(key) vex::input::Key::key,
    #include "special_keys.txt"
    #undef X
};

constexpr bool is_valid_key(u16 value)
{
    for (vex::input::Key k : valid_keys)
    if (static_cast<u16>(k) == value) return true;
    return false;
}

constexpr const char *get_keycode_name(vex::input::Key keycode)
{
    const char *buffer;
    switch (static_cast<u16>(keycode)) {
        #define X(label, name) case label: buffer = #name; break;
        #include "key_mapping.txt"
        #undef X
        default: buffer = "";
    }

    return buffer;
}

void vex::input::init(GLFWwindow *window)
{
    glfwSetCharModsCallback(window, +[](GLFWwindow*, u32 codepoint, s32 mods) -> void {
        vex::input::Keycode kc {};
        kc.codepoint = codepoint;
        kc.mods = mods;
        kc.print();
    });
    glfwSetKeyCallback(window, +[](GLFWwindow*, s32 key, s32 scancode, s32 action, s32 mods) -> void {
        (void) scancode;
        if (action == GLFW_RELEASE) return;

        if (key < 0) return;

        vex::input::Keycode kc {};
        kc.codepoint = static_cast<vex::input::Key>(key);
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
    KeycodeStr buffer;

    if (mods & GLFW_MOD_CONTROL) buffer.push("C-");
    if (mods & GLFW_MOD_ALT)     buffer.push("M-");
    if (mods & GLFW_MOD_SUPER)   buffer.push("s-");

    bool ok = true;
    std::visit(vex::lambda_overload {
        [&](const u32 &codepoint) -> void {
            usize size = vex::utils::codepoint_to_str(codepoint, buffer.data_mut() + buffer.size());
            buffer.size_mut() += size;
        },
        [&](const vex::input::Key &keycode)   -> void {
            if (!is_valid_key((u16)keycode)) {
                ok = false;
                return;
            }
            buffer.push(get_keycode_name(keycode));
        }
    }, codepoint);

    if (!ok) buffer.clear();
    return buffer;
}

void vex::input::Keycode::print() const
{
    auto repr = str();
    if (repr.size() != 0) std::println("{}", str().cstr());
}
