import vex.base;
import vex.input;
import vex.registry;
import vex.utils;
import vex.fatal;
import vex.os;
import vex.display;
import vex.ui;
import vex.editor;
import vex.commands;

s32 main(s32 argc, char **argv)
{
    (void) argc;
    (void) argv;

    vex::os::init();
    vex::fatal::init();
    vex::editor::init();
    vex::commands::register_all();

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
