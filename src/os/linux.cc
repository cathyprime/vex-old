module;
#include <xkbcommon/xkbcommon-x11.h>
#include <GLFW/glfw3.h>
#include <print>
#include <unistd.h>
#include <sys/mman.h>

module vex.os;
import vex.base;
import vex.fatal;

static xkb_context      *g_ctx    = nullptr;
static xkb_keymap       *g_keymap = nullptr;
static xkb_state        *g_state  = nullptr;
static xcb_connection_t *g_conn   = nullptr;

static xkb_mod_index_t g_altgr_index = XKB_MOD_INVALID;
static xkb_mod_index_t g_shift_index = XKB_MOD_INVALID;
static bool g_altgr_state = false;

#define stop(msg) do { deinit(); std::println(stderr, msg); return false; } while (0)
bool vex::os::init()
{
    g_ctx = xkb_context_new(XKB_CONTEXT_NO_FLAGS);
    if (!g_ctx) stop("Failed to create XKB context");

    g_conn = xcb_connect(nullptr, nullptr);

    if (xcb_connection_has_error(g_conn))
        stop("Failed to open XCB connection");

    if (!xkb_x11_setup_xkb_extension(g_conn,
            XKB_X11_MIN_MAJOR_XKB_VERSION, XKB_X11_MIN_MINOR_XKB_VERSION,
            XKB_X11_SETUP_XKB_EXTENSION_NO_FLAGS,
            nullptr, nullptr, nullptr, nullptr)) stop("Failed to set up XKB extension");

    int32_t device_id = xkb_x11_get_core_keyboard_device_id(g_conn);
    if (device_id == -1) stop("Failed to get core keyboard device");

    g_keymap = xkb_x11_keymap_new_from_device(g_ctx, g_conn, device_id, XKB_KEYMAP_COMPILE_NO_FLAGS);
    if (!g_keymap) stop("Failed to create XKB g_keymap from device");

    g_state = xkb_x11_state_new_from_device(g_keymap, g_conn, device_id);
    if (!g_state) stop("Failed to create XKB g_state");

    g_shift_index = xkb_keymap_mod_get_index(g_keymap, XKB_MOD_NAME_SHIFT);

    const char *altgr_names[] = {
        "ISO_Level3_Shift", "LevelThree", "Mod5", XKB_VMOD_NAME_LEVEL3, nullptr
    };
    for (const char **name = altgr_names; *name; ++name) {
        g_altgr_index = xkb_keymap_mod_get_index(g_keymap, *name);
        if (g_altgr_index != XKB_MOD_INVALID) break;
    }

    return true;
}
#undef stop

void vex::os::deinit() noexcept
{
    if (g_state)  { xkb_state_unref(g_state);   g_state   = nullptr; }
    if (g_keymap) { xkb_keymap_unref(g_keymap); g_keymap  = nullptr; }
    if (g_ctx)    { xkb_context_unref(g_ctx);   g_ctx     = nullptr; }
    if (g_conn)   { xcb_disconnect(g_conn);     g_conn    = nullptr; }
}

const char *vex::os::get_platform_name()
{
    return "Linux";
}

void vex::os::set_char_mods_callback(GLFWwindow *window, char_mods_cb_t f)
{
    glfwSetWindowUserPointer(window, reinterpret_cast<void*>(f));
    glfwSetKeyCallback(window, +[](GLFWwindow *win, s32 key, s32 scancode, s32 action, s32 mods) -> void {
        if (key == GLFW_KEY_RIGHT_ALT) {
            g_altgr_state = action == GLFW_PRESS;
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

        vex::KeyMod vex_mods = vex::KeyMod::None;
        if (mods & GLFW_MOD_SHIFT)   vex_mods |= vex::KeyMod::Shift;
        if (mods & GLFW_MOD_CONTROL) vex_mods |= vex::KeyMod::Ctrl;
        if (mods & GLFW_MOD_ALT)     vex_mods |= vex::KeyMod::Alt;
        if (mods & GLFW_MOD_SUPER)   vex_mods |= vex::KeyMod::Super;
        if (g_altgr_state)             vex_mods |= vex::KeyMod::AltGr;

        xkb_keycode_t xkbkey = static_cast<xkb_keycode_t>(scancode + 8);

        xkb_mod_mask_t depressed = 0;
        if (has(vex_mods, vex::KeyMod::AltGr) && g_altgr_index != XKB_MOD_INVALID)
            depressed |= (1u << g_altgr_index);
        if (has(vex_mods, vex::KeyMod::Shift) && g_shift_index != XKB_MOD_INVALID)
            depressed |= (1u << g_shift_index);

        xkb_mod_mask_t     prev_dep    = xkb_state_serialize_mods(g_state, XKB_STATE_MODS_DEPRESSED);
        xkb_layout_index_t prev_layout = xkb_state_serialize_layout(g_state, XKB_STATE_LAYOUT_EFFECTIVE);

        xkb_state_update_mask(g_state, depressed, 0, 0, 0, 0, prev_layout);
        xkb_keysym_t sym     = xkb_state_key_get_one_sym(g_state, xkbkey);
        uint32_t     unicode = xkb_keysym_to_utf32(sym);
        xkb_state_update_mask(g_state, prev_dep, 0, 0, 0, 0, prev_layout);

        auto cb = reinterpret_cast<char_mods_cb_t>(glfwGetWindowUserPointer(win));
        vex_mods &= ~(vex::KeyMod::Shift | vex::KeyMod::AltGr);
        cb(unicode, vex_mods);
    });
}

usize vex::os::memory::pagesize()
{
    return (usize)sysconf(_SC_PAGESIZE);
}

void *vex::os::memory::reserve(u64 size)
{
    void *out = mmap(NULL, size, PROT_NONE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (out == MAP_FAILED) {
        return nullptr;
    }

    return out;
}

bool vex::os::memory::commit(void *ptr, u64 size)
{
    return mprotect(ptr, size, PROT_READ | PROT_WRITE) == 0;
}

bool vex::os::memory::decommit(void *ptr, u64 size)
{
    s32 ret = mprotect(ptr, size, PROT_NONE);
    if (ret != 0) return false;
    ret = madvise(ptr, size, MADV_DONTNEED);
    return ret == 0;
}

bool vex::os::memory::release(void *ptr, u64 size)
{
    return munmap(ptr, size) == 0;
}
