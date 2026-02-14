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

s32 vex::os::translate_key(s32 key, vex::KeyMod mods)
{
    xkb_keycode_t xkbkey = glfw_key_to_os(key);
    xkb_mod_mask_t depressed = 0;

    if (has(mods, vex::KeyMod::AltGr)) {
        xkb_mod_index_t idx = xkb_keymap_mod_get_index(keymap, XKB_VMOD_NAME_LEVEL3);
        if (idx != XKB_MOD_INVALID)
            depressed |= (1 << idx);
    }

    if (has(mods, vex::KeyMod::Shift)) {
        xkb_mod_index_t idx = xkb_keymap_mod_get_index(keymap, XKB_MOD_NAME_SHIFT);
        if (idx != XKB_MOD_INVALID)
            depressed |= (1 << idx);
    }

    xkb_mod_mask_t prev_dep = xkb_state_serialize_mods(state, XKB_STATE_MODS_DEPRESSED);
    xkb_layout_index_t prev_layout = xkb_state_serialize_layout(state, XKB_STATE_LAYOUT_EFFECTIVE);

    xkb_state_update_mask(state, depressed, 0, 0, 0, 0, prev_layout);
    xkb_keysym_t sym = xkb_state_key_get_one_sym(state, xkbkey);
    xkb_state_update_mask(state, prev_dep, 0, 0, 0, 0, prev_layout);

    return static_cast<s32>(xkb_keysym_to_utf32(sym));
}
