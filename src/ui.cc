module;
#include <imgui.h>
export module vex.ui;

import vex.base;
import vex.buffer;
import vex.editor;

export namespace vex::ui {
    void update();
}

void render_buffer(const vex::buffer::Buffer &buf, ImVec4 rect, usize cursor_line, usize cursor_col)
{
    ImDrawList *draw = ImGui::GetWindowDrawList();
    float line_h    = ImGui::GetTextLineHeightWithSpacing();
    ImVec2 origin   = {rect.x, rect.y};

    for (usize i = 0; i < buf.contents.size(); ++i) {
        const auto &line = buf.contents[i];
        ImVec2 lpos = {origin.x, origin.y + (float)i * line_h};

        if (i == cursor_line) {
            float prefix_w = ImGui::CalcTextSize(line.c_str(), line.c_str() + cursor_col).x;
            float char_w   = ImGui::CalcTextSize("X").x;
            draw->AddRectFilled(
                {lpos.x + prefix_w,          lpos.y},
                {lpos.x + prefix_w + char_w, lpos.y + line_h},
                IM_COL32(200, 200, 200, 180));
        }

        ImGui::SetCursorScreenPos(lpos);
        ImGui::TextUnformatted(line.c_str(), line.c_str() + line.size());
    }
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

    ImGui::PushStyleVar(ImGuiStyleVar_WindowMinSize, ImVec2(0, 0));

    ImGui::SetNextWindowPos({0, 0});
    ImGui::SetNextWindowSize({screenW, screenH - (lh * 3)});
    ImGui::Begin("##editor", nullptr, flags);
    {
        auto &ed  = vex::editor::get();
        auto &cur = ed.cursors[0];
        ImVec2 pos  = ImGui::GetWindowPos();
        ImVec2 size = ImGui::GetWindowSize();
        render_buffer(ed.buffers[ed.active], {pos.x, pos.y, size.x, size.y}, cur.line, cur.col);
    }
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

