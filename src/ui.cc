module;
#include <print>
#include <imgui.h>
export module vex.ui;

export namespace vex::ui {
    void update(float screenW, float screenH);
}

void vex::ui::update(float screenW, float screenH)
{
// #ifdef VEX_DEBUG
//     ImGui::ShowDemoWindow();
// #endif

    float lh  = ImGui::GetTextLineHeightWithSpacing();
    int flags = ImGuiWindowFlags_NoTitleBar | ImGuiWindowFlags_NoResize |
                ImGuiWindowFlags_NoMove     | ImGuiWindowFlags_NoBringToFrontOnFocus;

    ImGui::SetNextWindowPos({0, 0});
    ImGui::SetNextWindowSize({screenW, screenH - (lh * 3)});
    ImGui::Begin("##editor", nullptr, flags);
    ImGui::End();

    ImGui::SetNextWindowPos({0, screenH - lh * 3});
    ImGui::SetNextWindowSize({screenW, lh});
    ImGui::SetNextWindowBgAlpha(1.0f);
    ImGui::PushStyleColor(ImGuiCol_WindowBg, ImVec4(0.2f, 0.4f, 0.6f, 1.0f));
    ImGui::Begin("##status", nullptr, flags);
    ImGui::PopStyleColor();
    ImGui::End();

    ImGui::SetNextWindowPos({0, screenH - lh * 2});
    ImGui::SetNextWindowSize({screenW, lh * 2});
    ImGui::Begin("##echo", nullptr, flags);
    ImGui::End();
}
