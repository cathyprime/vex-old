module;
#include <string>
#include <vector>
export module vex.editor;

import vex.base;
import vex.buffer;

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
}

static vex::editor::Editor g_editor;

void vex::editor::init()
{
    g_editor.buffers.push_back(vex::buffer::Buffer{{""}});
    g_editor.active = 0;
    g_editor.cursors.push_back(Cursor{0, 0, 0});
}

vex::editor::Editor &vex::editor::get()
{
    return g_editor;
}
