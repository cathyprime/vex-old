// this file shouldn't have any includes except GLFW/glfw3.h
// everything else should be done inside other modules

#include <cstdlib>
#include <cstring>
#include <print>
#include <cassert>
#include <new>
#include <typeinfo>
#include <GLFW/glfw3.h>

import vex.types;
// import vex.input;
import vex.registry;
import vex.utils;
import vex.fatal;
// import vex.display;

char buffer[1024];
usize buffer_idx = 0;
bool needs_redraw = false;
static bool ignore_input = false;

void char_mod_callback(GLFWwindow*, unsigned int codepoint, int mods)
{
    vex::utils::print_emacs_key(codepoint, mods);

    if (codepoint == GLFW_KEY_X && (mods & GLFW_MOD_CONTROL)) {
        if (auto cmd = vex::registry::commands.find("hello-world")) {
            cmd->run();
        }
    }
}

void framebuffer_size_callback(GLFWwindow *window, int width, int height)
{
    (void)window;
    (void)width;
    (void)height;
    needs_redraw = true;
}

int main(int argc, char **argv)
{
    (void) argc;
    (void) argv;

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

    glfwMakeContextCurrent(window);
    glfwSetCharModsCallback(window, char_mod_callback);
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
