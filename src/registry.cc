module;
#include <string>
#include <cassert>
#include <functional>
#include <limits>
export module vex.registry;

import vex.base;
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

        using MaybeID = Optional<CommandID, InvalidID>;
        MaybeID find_id(std::string name);

    private:
        std::vector<Command> m_commands;
        std::unordered_map<std::string, CommandID> m_name_to_id;
    };

    extern Registry commands;

}

vex::registry::Registry vex::registry::commands;

vex::registry::CommandID vex::registry::Registry::register_command(vex::registry::Command &&cmd)
{
    CommandID id = m_commands.size();
    assert(id != InvalidID && "Too many commands!");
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
