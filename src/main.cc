#include <GLFW/glfw3.h>
import vex.types;
import vex.input;
import vex.registry;
import vex.utils;
import vex.fatal;
import vex.os;
import vex.display;
import vex.ui;

s32 main(s32 argc, char **argv)
{
    (void) argc;
    (void) argv;

    vex::os::init();
    vex::fatal::init();
    // vex::registry::commands.register_command({
    //     .name = "hello-world",
    //     .description = "print hello world in stdout",
    //     .run = []() {
    //         std::println("Hello, World!");
    //     }
    // });

    auto *window = vex::display::init();
    vex::input::init(window);

    while (!vex::display::should_close()) {
        vex::display::poll_events();
        vex::display::begin_frame();
        int w, h;
        glfwGetFramebufferSize(vex::display::get_window(), &w, &h);
        vex::ui::update((float)w, (float)h);
        vex::display::end_frame();
    }

    vex::display::deinit();
    vex::os::deinit();
    return 0;
}
