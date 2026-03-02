module;
#include <string>
#include <functional>
#include <limits>
export module vex.registry;

import vex.base;
import vex.fatal;
import vex.optional;

export namespace vex::registry {

    using CommandID = u32;

    struct Command {
        std::string name;
        std::string description;
        std::function<void()> run;
    };

    struct Registry {

        constexpr static CommandID InvalidID = std::numeric_limits<CommandID>::max();

        CommandID register_command(Command &&cmd);
        const Command *find(std::string name);
        void bind(std::string keycode_str, std::string command_name);
        bool dispatch(std::string keycode_str);

        using MaybeID = Optional<CommandID, InvalidID>;
        MaybeID find_id(std::string name);

    private:
        std::vector<Command> m_commands;
        std::unordered_map<std::string, CommandID> m_name_to_id;
        std::unordered_map<std::string, CommandID> m_keybindings;
    };

    extern Registry commands;

}

vex::registry::Registry vex::registry::commands;

vex::registry::CommandID vex::registry::Registry::register_command(vex::registry::Command &&cmd)
{
    CommandID id = m_commands.size();
    vex::fatal::assert_true(id != InvalidID, "Too many commands!");
    m_name_to_id.emplace(cmd.name, id);
    m_commands.push_back(std::move(cmd));
    return id;
}

const vex::registry::Command *vex::registry::Registry::find(std::string name)
{
    auto it = m_name_to_id.find(name);
    if (it == m_name_to_id.end()) {
        return nullptr;
    } else {
        return &m_commands[it->second];
    }
}

vex::registry::Registry::MaybeID vex::registry::Registry::find_id(std::string name)
{
    auto it = m_name_to_id.find(name);
    if (it == m_name_to_id.end()) {
        return MaybeID{};
    } else {
        return it->second;
    }
}

void vex::registry::Registry::bind(std::string keycode_str, std::string command_name)
{
    auto id = find_id(command_name);
    if (id) m_keybindings.emplace(std::move(keycode_str), *id);
}

bool vex::registry::Registry::dispatch(std::string keycode_str)
{
    auto it = m_keybindings.find(keycode_str);
    if (it == m_keybindings.end()) return false;
    m_commands[it->second].run();
    return true;
}
