module;
#include <imgui.h>
#include <imgui_impl_glfw.h>
#include <imgui_impl_opengl3.h>
#include <GLFW/glfw3.h>
#include <iosevka.h>
export module vex.display;

import vex.types;
import vex.fatal;

export namespace vex::display {
    bool should_close();
    GLFWwindow *init();
    void poll_events();
    void deinit();

    template<typename F>
    void present(F f);
}

static constexpr int   WINDOW_W  = 1280;
static constexpr int   WINDOW_H  = 800;
static constexpr float FONT_SIZE = 16.0f;
static constexpr const char *GLSL_VERSION = "#version 130";

static ImVec4 clear_color = ImVec4(0.45f, 0.55f, 0.60f, 1.00f);
static GLFWwindow *window = nullptr;

static float init_glfw()
{
    glfwInitHint(GLFW_PLATFORM, GLFW_PLATFORM_X11);
    vex::fatal::assert_true(glfwInit());
    glfwWindowHint(GLFW_CONTEXT_VERSION_MAJOR, 3);
    glfwWindowHint(GLFW_CONTEXT_VERSION_MINOR, 0);

    float scale = ImGui_ImplGlfw_GetContentScaleForMonitor(glfwGetPrimaryMonitor());
    window = glfwCreateWindow((int)(WINDOW_W * scale), (int)(WINDOW_H * scale), "vex", nullptr, nullptr);
    vex::fatal::assert_true(window);

    glfwMakeContextCurrent(window);
    glfwSwapInterval(1);
    return scale;
}

static void init_imgui(float scale)
{
    IMGUI_CHECKVERSION();
    ImGui::CreateContext();
    ImGuiIO& io = ImGui::GetIO();
    io.IniFilename = nullptr;
    io.ConfigFlags |= ImGuiConfigFlags_NavEnableKeyboard;
    io.ConfigFlags |= ImGuiConfigFlags_ViewportsEnable;

    ImGui::StyleColorsDark();

    ImGuiStyle& style = ImGui::GetStyle();
    style.ScaleAllSizes(scale);
    style.FontScaleDpi = scale;

    ImGui_ImplGlfw_InitForOpenGL(window, true);
    ImGui_ImplOpenGL3_Init(GLSL_VERSION);

    ImFontConfig font_cfg;
    font_cfg.FontDataOwnedByAtlas = false;
    io.Fonts->AddFontFromMemoryTTF(Iosevka_Regular_ttc, (int)Iosevka_Regular_ttc_len, FONT_SIZE * scale, &font_cfg);
}

GLFWwindow *vex::display::init()
{
    float scale = init_glfw();
    init_imgui(scale);
    return window;
}

void vex::display::poll_events()
{
    glfwPollEvents();
}

void begin_frame_impl();
void end_frame_impl();

export template<typename F>
void vex::display::present(F f)
{
    begin_frame_impl();
    f();
    end_frame_impl();
}

void begin_frame_impl()
{
    ImGui_ImplOpenGL3_NewFrame();
    ImGui_ImplGlfw_NewFrame();
    ImGui::NewFrame();
}

void end_frame_impl()
{
    ImGui::Render();
    ImGuiIO &io = ImGui::GetIO();
    int display_w, display_h;
    glfwGetFramebufferSize(window, &display_w, &display_h);
    glViewport(0, 0, display_w, display_h);
    glClearColor(clear_color.x * clear_color.w, clear_color.y * clear_color.w, clear_color.z * clear_color.w, clear_color.w);
    glClear(GL_COLOR_BUFFER_BIT);
    ImGui_ImplOpenGL3_RenderDrawData(ImGui::GetDrawData());

    if (io.ConfigFlags & ImGuiConfigFlags_ViewportsEnable)
    {
        GLFWwindow *backup_current_context = glfwGetCurrentContext();
        ImGui::UpdatePlatformWindows();
        ImGui::RenderPlatformWindowsDefault();
        glfwMakeContextCurrent(backup_current_context);
    }
    glfwSwapBuffers(window);
}

bool vex::display::should_close()
{
    return glfwWindowShouldClose(window);
}

void vex::display::deinit()
{
    ImGui_ImplOpenGL3_Shutdown();
    ImGui_ImplGlfw_Shutdown();
    ImGui::DestroyContext();
    glfwTerminate();
}
