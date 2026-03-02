module;
#include <string>
#include <vector>
export module vex.editor;

import vex.base;
import vex.buffer;
import vex.utils;

export namespace vex::editor {
    struct Cursor {
        usize buffer;   // index into Editor::buffers
        usize line;
        usize col;
    };

    struct Editor {
        std::vector<vex::buffer::Buffer> buffers;
        vex::buffer::Buffer minibuffer;
        std::vector<Cursor> cursors;
        usize active;       // index into buffers
    };

    void init();
    Editor &get();

    void self_insert(s32 codepoint);
    void delete_backward();
    void newline();
}

static vex::editor::Editor g_editor;

void vex::editor::init()
{
    g_editor.buffers.push_back(vex::buffer::Buffer{{""}});
    g_editor.active = 0;
    g_editor.cursors.push_back(Cursor{
        .buffer = 0,
        .line = 0,
        .col = 0
    });
}

vex::editor::Editor &vex::editor::get()
{
    return g_editor;
}

void vex::editor::self_insert(s32 codepoint)
{
    auto &cur  = g_editor.cursors[0];
    auto &line = g_editor.buffers[g_editor.active].contents[cur.line];
    char tmp[5] = {};
    usize n = (usize)vex::utils::codepoint_to_str((u32)codepoint, tmp);
    line.insert(cur.col, tmp, n);
    cur.col += n;
}

void vex::editor::delete_backward()
{
    auto &cur  = g_editor.cursors[0];
    auto &buf  = g_editor.buffers[g_editor.active];
    auto &line = buf.contents[cur.line];
    if (cur.col > 0) {
        usize pos = cur.col - 1;
        while (pos > 0 && (line[pos] & 0xC0) == 0x80) --pos;
        line.erase(pos, cur.col - pos);
        cur.col = pos;
    } else if (cur.line > 0) {
        auto &prev    = buf.contents[cur.line - 1];
        usize new_col = prev.size();
        prev += line;
        buf.contents.erase(buf.contents.begin() + (s64)cur.line);
        cur.line -= 1;
        cur.col = new_col;
    }
}

void vex::editor::newline()
{
    auto &cur  = g_editor.cursors[0];
    auto &buf  = g_editor.buffers[g_editor.active];
    auto &line = buf.contents[cur.line];
    std::string tail = line.substr(cur.col);
    line.resize(cur.col);
    buf.contents.insert(buf.contents.begin() + (s64)cur.line + 1, tail);
    cur.line += 1;
    cur.col = 0;
}
