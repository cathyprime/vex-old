// this file shouldn't have any includes except GLFW/glfw3.h
// everything else should be done inside other modules

#include <cstdlib>
#include <cstring>
#include <print>
#include <cassert>
#include <cstring>
#include <new>
#include <typeinfo>
#include <GLFW/glfw3.h>
#include <sstream>

import vex.types;
import vex.input;
import vex.registry;
import vex.utils;
import vex.fatal;
import vex.os;
// import vex.display;

char buffer[1024];
usize buffer_idx = 0;
bool needs_redraw = false;

void framebuffer_size_callback(GLFWwindow *window, s32 width, s32 height)
{
    (void)window;
    (void)width;
    (void)height;
    needs_redraw = true;
}

s32 main(s32 argc, char **argv)
{
    (void) argc;
    (void) argv;

    std::println("{}", vex::os::get_platform_name());
    vex::fatal::init();
    vex::registry::commands.register_command({
        .name = "hello-world",
        .description = "print hello world in stdout",
        .run = []() {
            std::println("Hello, World!");
        }
    });

    memset(buffer, 0, 1024);

    vex::fatal::assert_true(glfwInit());
    glfwWindowHint(GLFW_CONTEXT_VERSION_MAJOR, 3);
    glfwWindowHint(GLFW_CONTEXT_VERSION_MINOR, 3);
    glfwWindowHint(GLFW_OPENGL_PROFILE, GLFW_OPENGL_CORE_PROFILE);

    GLFWwindow *window = vex::fatal::assert_true(glfwCreateWindow(800, 600, "vex", nullptr, nullptr));

    vex::input::init(window);
    glfwMakeContextCurrent(window);
    glfwSetFramebufferSizeCallback(window, framebuffer_size_callback);

    // display::init();
    needs_redraw = true;

    while (!glfwWindowShouldClose(window)) {
        if (needs_redraw) {
            // display::update(buffer);
            needs_redraw = false;
        }

        // display::present();
        glfwSwapBuffers(window);
        glfwPollEvents();
    }

    // display::quit();
    glfwTerminate();
    return 0;
}
