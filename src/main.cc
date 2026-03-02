module;
#include <functional>

import vex.base;
import vex.input;
import vex.registry;
import vex.utils;
import vex.fatal;
import vex.os;
import vex.display;
import vex.ui;
import vex.editor;

s32 main(s32 argc, char **argv)
{
    (void) argc;
    (void) argv;

    vex::os::init();
    vex::fatal::init();
    vex::editor::init();

    vex::registry::commands.register_command({
        .name = "self-insert",
        .description = "Insert typed character at cursor",
        .run = []() { vex::editor::self_insert(vex::input::current_keycode().codepoint); }
    });
    vex::registry::commands.register_command({
        .name = "delete-backward-char",
        .description = "Delete character before cursor",
        .run = []() { vex::editor::delete_backward(); }
    });
    vex::registry::commands.register_command({
        .name = "newline",
        .description = "Insert newline and split line",
        .run = []() { vex::editor::newline(); }
    });
    vex::registry::commands.bind("<bs>",  "delete-backward-char");
    vex::registry::commands.bind("<ret>", "newline");

    auto *window = vex::display::init();
    vex::input::init(window);

    while (!vex::display::should_close()) {
        vex::display::poll_events();
        vex::display::begin_frame();
        vex::ui::update();
        vex::display::end_frame();
    }

    vex::display::deinit();
    vex::os::deinit();
    return 0;
}
