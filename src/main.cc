// this file shouldn't have any includes except GLFW/glfw3.h
// everything else should be done inside other modules

#include <cstdlib>
#include <cstring>
#include <print>
#include <cassert>
#include <cstring>
#include <new>
#include <typeinfo>
#include <imgui.h>
#include <imgui_impl_glfw.h>
#include <imgui_impl_opengl3.h>
#include <GLFW/glfw3.h>
#include <sstream>

import vex.types;
import vex.input;
import vex.registry;
import vex.utils;
import vex.fatal;
import vex.os;
import vex.display;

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

    vex::os::init();
    vex::fatal::init();
    vex::registry::commands.register_command({
        .name = "hello-world",
        .description = "print hello world in stdout",
        .run = []() {
            std::println("Hello, World!");
        }
    });

    memset(buffer, 0, 1024);

    auto *window = vex::display::init();
    vex::input::init(window);
    ImGui_ImplGlfw_InitForOpenGL(window, true);

    // display::init();
    needs_redraw = true;

    while (!glfwWindowShouldClose(window)) {
        glfwPollEvents();
        ImGui_ImplOpenGL3_NewFrame();
        ImGui_ImplGlfw_NewFrame();
        ImGui::NewFrame();

        vex::display::present();
    }

    // display::quit();
    vex::os::deinit();
    glfwTerminate();
    return 0;
}
