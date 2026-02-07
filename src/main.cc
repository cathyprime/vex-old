// this file shouldn't have any includes except GLFW/glfw3.h
// everything else should be done inside other modules

#include <cstdlib>
#include <cstring>
#include <cstdio>
#include <cassert>
#include <new>
#include <typeinfo>
#include <GLFW/glfw3.h>

import vex.types;
// import vex.sdl_wrappers;
// import vex.input;
import vex.registry;
// import vex.display;

char buffer[1024];
usize buffer_idx = 0;
bool needs_redraw = false;
static bool ignore_input = false;

int codepoint_to_str(unsigned int utf, char *out)
{
    if (!out) return 0;

    if (utf <= 0x7F) {
        // Plain ASCII
        out[0] = (char) utf;
        out[1] = 0;
        return 1;
    }

    if (utf <= 0x07FF) {
        // 2-byte ubufnicode
        out[0] = (char) (((utf >> 6) & 0x1F) | 0xC0);
        out[1] = (char) (((utf >> 0) & 0x3F) | 0x80);
        out[2] = 0;
        return 2;
    }

    if (utf <= 0xFFFF) {
        // 3-byte unicode
        out[0] = (char) (((utf >> 12) & 0x0F) | 0xE0);
        out[1] = (char) (((utf >>  6) & 0x3F) | 0x80);
        out[2] = (char) (((utf >>  0) & 0x3F) | 0x80);
        out[3] = 0;
        return 3;
    }

    if (utf <= 0x10FFFF) {
        // 4-byte unicode
        out[0] = (char) (((utf >> 18) & 0x07) | 0xF0);
        out[1] = (char) (((utf >> 12) & 0x3F) | 0x80);
        out[2] = (char) (((utf >>  6) & 0x3F) | 0x80);
        out[3] = (char) (((utf >>  0) & 0x3F) | 0x80);
        out[4] = 0;
        return 4;
    }

    // error - use replacement character
    out[0] = (char) 0xEF;
    out[1] = (char) 0xBF;
    out[2] = (char) 0xBD;
    out[3] = 0;
    return 0;
}

void print_emacs_key(unsigned int codepoint, int mods)
{
    if (mods & GLFW_MOD_CONTROL) printf("C-");
    if (mods & GLFW_MOD_ALT) printf("M-");
    if (mods & GLFW_MOD_SUPER) printf("s-");

    char buf[5];
    assert(codepoint_to_str(codepoint, buf) != 0);
    printf("%s\n", buf);
}

void char_mod_callback(GLFWwindow *window, unsigned int codepoint, int mods)
{
    print_emacs_key(codepoint, mods);

    (void) window;

    if (codepoint == GLFW_KEY_X && (mods & GLFW_MOD_CONTROL)) {
        if (auto cmd = vex::command_registry.find("hello-world")) {
            cmd->run();
        }
    }
}

static void framebuffer_size_callback(GLFWwindow *window, int width, int height)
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

    vex::command_registry.register_command({
        .name = "hello-world",
        .description = "print hello world in stdout",
        .run = []() {
            printf("Hello, World!\n");
        }
    });

    memset(buffer, 0, 1024);

    if (!glfwInit()) {
        return -1;
    }

    glfwWindowHint(GLFW_CONTEXT_VERSION_MAJOR, 3);
    glfwWindowHint(GLFW_CONTEXT_VERSION_MINOR, 3);
    glfwWindowHint(GLFW_OPENGL_PROFILE, GLFW_OPENGL_CORE_PROFILE);

    GLFWwindow *window = glfwCreateWindow(800, 600, "vex", nullptr, nullptr);
    if (!window) {
        glfwTerminate();
        return -1;
    }

    glfwMakeContextCurrent(window);
    glfwSetCharModsCallback(window, char_mod_callback);
    glfwSetFramebufferSizeCallback(window, framebuffer_size_callback);

    // display::init();
    needs_redraw = true;

    // Main loop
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
