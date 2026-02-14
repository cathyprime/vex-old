export module vex.os;
import vex.types;

export namespace vex::os {
    bool init();
    void deinit() noexcept;

    const char *get_platform_name();
    s32 translate_key(s32 scancode, vex::KeyMod mods);
}
