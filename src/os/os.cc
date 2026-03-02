module;
#include <GLFW/glfw3.h>
export module vex.os;
import vex.base;
import vex.types;

export namespace vex::os {
    bool init();
    void deinit() noexcept;

    const char *get_platform_name();

    typedef void(*char_mods_cb_t)(s32 codepoint, vex::KeyMod mods);
    void set_char_mods_callback(GLFWwindow *window, char_mods_cb_t f);

    namespace memory {
        usize pagesize();
        void *reserve(u64 size);
        bool commit(void *ptr, u64 size);
        bool decommit(void *ptr, u64 size);
        bool release(void *ptr, u64 size);
    }
}
