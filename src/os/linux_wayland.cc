module;
#include <xkbcommon/xkbcommon.h>
#include <GLFW/glfw3.h>
#include <cstring>
#include <fstream>
#include <print>
module vex.os;
import vex.types;
import vex.fatal;

static xkb_context *ctx = nullptr;
static xkb_keymap *keymap = nullptr;
static xkb_state *state = nullptr;
static xkb_mod_index_t altgr_index = XKB_MOD_INVALID;
static xkb_mod_index_t shift_index = XKB_MOD_INVALID;

const char *detect_keyboard_layout()
{
    // 1. Check explicit environment variables first
    const char *layout = std::getenv("XKB_DEFAULT_LAYOUT");
    if (layout) {
        std::println("Using XKB_DEFAULT_LAYOUT: {}", layout);
        return layout;
    }

    // 2. Try localectl
    FILE *pipe = popen("localectl status 2>/dev/null", "r");
    if (pipe) {
        static char buffer[256];
        char line[256];

        while (fgets(line, sizeof(line), pipe) != nullptr) {
            const char *keymap_prefix = "VC Keymap:";
            char *keymap_pos = strstr(line, keymap_prefix);

            if (keymap_pos) {
                keymap_pos += strlen(keymap_prefix);
                while (*keymap_pos == ' ' || *keymap_pos == '\t') {
                    keymap_pos++;
                }

                size_t i = 0;
                while (keymap_pos[i] && keymap_pos[i] != '\n' &&
                    keymap_pos[i] != ' ' && i < sizeof(buffer) - 1) {
                    buffer[i] = keymap_pos[i];
                    i++;
                }
                buffer[i] = '\0';

                pclose(pipe);

                if (strlen(buffer) > 0 && strcmp(buffer, "(unset)") != 0) {
                    std::println("Layout from localectl: {}", buffer);
                    return buffer;
                }
                break;
            }
        }
        pclose(pipe);
    }

    // 3. Try reading /etc/vconsole.conf
    std::ifstream vconsole("/etc/vconsole.conf");
    if (vconsole.is_open()) {
        std::string line;
        while (std::getline(vconsole, line)) {
            if (line.starts_with("KEYMAP=")) {
                static std::string keymap = line.substr(7);
                std::println("Layout from /etc/vconsole.conf: {}", keymap);
                return keymap.c_str();
            }
        }
    }

    // 4. Try reading /etc/default/keyboard
    std::ifstream keyboard("/etc/default/keyboard");
    if (keyboard.is_open()) {
        std::string line;
        while (std::getline(keyboard, line)) {
            if (line.starts_with("XKBLAYOUT=")) {
                size_t start = line.find('"');
                size_t end = line.rfind('"');
                if (start != std::string::npos && end != std::string::npos && end > start) {
                    static std::string xkb_layout = line.substr(start + 1, end - start - 1);
                    std::println("Layout from /etc/default/keyboard: {}", xkb_layout);
                    return xkb_layout.c_str();
                }
            }
        }
    }

    // 5. Parse from locale as fallback
    const char *locale = std::getenv("LANG");
    if (locale && strlen(locale) >= 2) {
        static char lang[3] = {0};
        lang[0] = locale[0];
        lang[1] = locale[1];
        std::println("Layout from LANG: {}", lang);
        return lang;
    }

    // 6. Final fallback
    std::println("Using default layout: us");
    return "us";
}

#define stop() do { deinit(); return false; } while (0)
bool vex::os::init()
{
    ctx = xkb_context_new(XKB_CONTEXT_NO_FLAGS);
    if (!ctx) {
        std::println(stderr, "Failed to create XKB context");
        return false;
    }

    const char *layout = detect_keyboard_layout();

    struct xkb_rule_names names = {
        .rules = nullptr,
        .model = nullptr,
        .layout = layout,
        .variant = nullptr,
        .options = nullptr
    };

    keymap = xkb_keymap_new_from_names2(ctx, &names, XKB_KEYMAP_FORMAT_TEXT_V2, XKB_KEYMAP_COMPILE_NO_FLAGS);
    if (!keymap) {
        std::println(stderr, "Failed to create XKB keymap");
        xkb_context_unref(ctx);
        return false;
    }

    state = xkb_state_new(keymap);
    if (!state) {
        std::println(stderr, "Failed to create XKB state");
        xkb_keymap_unref(keymap);
        xkb_context_unref(ctx);
        return false;
    }

    shift_index = xkb_keymap_mod_get_index(keymap, XKB_MOD_NAME_SHIFT);
    const char *altgr_names[] = {
        "ISO_Level3_Shift",
        "LevelThree",
        "Mod5",
        XKB_VMOD_NAME_LEVEL3,
        nullptr
    };

    for (const char **name = altgr_names; *name != nullptr; ++name) {
        altgr_index = xkb_keymap_mod_get_index(keymap, *name);
        if (altgr_index != XKB_MOD_INVALID) {
            std::println("Found AltGr as '{}' at index {}", *name, altgr_index);
            break;
        }
    }

    xkb_layout_index_t num_layouts = xkb_keymap_num_layouts(keymap);
    std::println("Loaded {} layout(s):", num_layouts);
    for (xkb_layout_index_t i = 0; i < num_layouts; i++) {
        const char *layout_name = xkb_keymap_layout_get_name(keymap, i);
        std::println("  Layout {}: {}", i, layout_name ? layout_name : "unnamed");
    }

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

s32 vex::os::translate_key(s32 scancode, vex::KeyMod mods)
{
    vex::fatal::assert_true(ctx, "ctx uninitialized");
    vex::fatal::assert_true(keymap, "keymap uninitialized");
    vex::fatal::assert_true(state, "state uninitizlized");
    xkb_keycode_t xkbkey = scancode + 8;
    xkb_mod_mask_t depressed = 0;

    if (has(mods, vex::KeyMod::AltGr) && altgr_index != XKB_MOD_INVALID)
        depressed |= (1 << altgr_index);

    if (has(mods, vex::KeyMod::Shift) && shift_index != XKB_MOD_INVALID)
        depressed |= (1 << shift_index);

    xkb_mod_mask_t prev_dep = xkb_state_serialize_mods(state, XKB_STATE_MODS_DEPRESSED);
    xkb_layout_index_t prev_layout = xkb_state_serialize_layout(state, XKB_STATE_LAYOUT_EFFECTIVE);

    xkb_state_update_mask(state, depressed, 0, 0, 0, 0, prev_layout);
    xkb_keysym_t sym = xkb_state_key_get_one_sym(state, xkbkey);
    uint32_t unicode = xkb_keysym_to_utf32(sym);
    xkb_state_update_mask(state, prev_dep, 0, 0, 0, 0, prev_layout);
    return static_cast<s32>(unicode);
}
