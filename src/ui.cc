module;
#include <imgui.h>
export module vex.ui;

export namespace vex::ui {
    void update();
}

void vex::ui::update()
{
#ifdef VEX_DEBUG
    ImGui::ShowDemoWindow();
#endif

    // ImGui::Begin("vex");
    // ImGui::End();
}
