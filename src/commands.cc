module;
#include <functional>
export module vex.commands;

import vex.registry;
import vex.editor;
import vex.input;

export namespace vex::commands {
    void register_all();
}

void vex::commands::register_all()
{
    vex::registry::commands.register_command({
        .name = "self-insert",
        .description = "Insert typed character at cursor",
        .run = []() { vex::editor::self_insert(vex::input::current_keycode().codepoint); }
    });
    vex::registry::commands.register_command({
        .name = "delete-backward-char",
        .description = "Delete character before cursor",
        .run = []() { vex::editor::delete_backward(); }
    });
    vex::registry::commands.register_command({
        .name = "newline",
        .description = "Insert newline and split line",
        .run = []() { vex::editor::newline(); }
    });

    vex::registry::commands.bind("<bs>",  "delete-backward-char");
    vex::registry::commands.bind("<ret>", "newline");
}
