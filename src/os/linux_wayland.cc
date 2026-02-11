module;
#include <xkbcommon/xkbcommon.h>
#include <GLFW/glfw3.h>
module vex.os;
import vex.types;

static xkb_context *ctx = nullptr;
static xkb_keymap *keymap = nullptr;
static xkb_state *state = nullptr;

xkb_keycode_t glfw_key_to_os(s32 keycode)
{
    xkb_keycode_t kc;
    return kc;
}

#define stop() do { deinit(); return false; } while (0)
bool vex::os::init()
{
    ctx = xkb_context_new(XKB_CONTEXT_NO_FLAGS);
    if (!ctx) stop();

    keymap = xkb_keymap_new_from_names2(ctx, nullptr, XKB_KEYMAP_FORMAT_TEXT_V2, XKB_KEYMAP_COMPILE_NO_FLAGS);
    if (!keymap) stop();

    state = xkb_state_new(keymap);
    if (!state) stop();

    return true;
}

#define free_clear_with(what, with) do { with(what); (what) = nullptr; } while(0)
void vex::os::deinit() noexcept
{
    if (state)  free_clear_with(state, xkb_state_unref);
    if (keymap) free_clear_with(keymap, xkb_keymap_unref);
    if (ctx)    free_clear_with(ctx, xkb_context_unref);
}

const char *vex::os::get_platform_name()
{
    return "Linux/Wayland";
}

s32 vex::os::translate_key(s32 key, s32 mods)
{
    xkb_keycode_t xkbkey = glfw_key_to_os(key);
    // if (mods & GLFW_MOD_SHIFT)
    // if (mods & GLFW_MOD_SHIFT)
    return false;
}
