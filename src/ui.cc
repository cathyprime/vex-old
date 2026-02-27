module;
#include <print>
#include <imgui.h>
export module vex.ui;

export namespace vex::ui {
    void update();
}

void vex::ui::update()
{
#ifdef VEX_DEBUG
    ImGui::ShowDemoWindow();
    ImGui::ShowMetricsWindow();
#endif

    float lh  = ImGui::GetTextLineHeightWithSpacing();
    int flags = ImGuiWindowFlags_NoTitleBar  | ImGuiWindowFlags_NoResize |
                ImGuiWindowFlags_NoMove      | ImGuiWindowFlags_NoBringToFrontOnFocus |
                ImGuiWindowFlags_NoScrollbar | ImGuiWindowFlags_NoScrollWithMouse;

    float screenW = ImGui::GetIO().DisplaySize.x;
    float screenH = ImGui::GetIO().DisplaySize.y;

    std::println("lh={} screenH={}", lh, screenH);

    std::println("editor 740 == {}", screenH - (lh * 3));
    std::println("status 20  == {}", lh);
    std::println("echo   40  == {}", lh * 2);

    std::println("editor 0   == {}", 0);
    std::println("status 740 == {}", screenH - lh * 3);
    std::println("echo   760 == {}", screenH - lh * 2);

    ImGui::PushStyleVar(ImGuiStyleVar_WindowMinSize, ImVec2(0, 0));

    ImGui::SetNextWindowPos({0, 0});
    ImGui::SetNextWindowSize({screenW, screenH - (lh * 3)});
    ImGui::Begin("##editor", nullptr, flags);
    ImGui::End();

    ImGui::SetNextWindowPos({0, screenH - lh * 3});
    ImGui::SetNextWindowSize({screenW, lh});
    ImGui::PushStyleColor(ImGuiCol_WindowBg, ImVec4(0.2f, 0.4f, 0.6f, 1.0f));
    ImGui::Begin("##status", nullptr, flags);
    ImGui::End();
    ImGui::PopStyleColor();

    ImGui::SetNextWindowPos({0, screenH - lh * 2});
    ImGui::SetNextWindowSize({screenW, lh * 2});
    ImGui::PushStyleColor(ImGuiCol_WindowBg, ImVec4(0.6f, 0.2f, 0.2f, 1.0f));
    ImGui::Begin("##echo", nullptr, flags);
    ImGui::End();
    ImGui::PopStyleColor();

    ImGui::PopStyleVar();
}
