module;
#include <prelude.hh>
export module vex.registry;

import vex.types;
import vex.optional;

export namespace vex {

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
        std::vector<Command> commands;
        std::unordered_map<std::string, CommandID> name_to_id;
    };

    extern Registry command_registry;

}

vex::Registry vex::command_registry;

vex::CommandID vex::Registry::register_command(vex::Command &&cmd)
{
    CommandID id = commands.size();
    assert(id != InvalidID && "Too many commands!");
    name_to_id.emplace(cmd.name, id);
    commands.push_back(std::move(cmd));
    return id;
}

const vex::Command *vex::Registry::find(std::string name)
{
    auto it = name_to_id.find(name);
    if (it == name_to_id.end()) {
        return nullptr;
    } else {
        return &commands[it->second];
    }
}

vex::Registry::MaybeID vex::Registry::find_id(std::string name)
{
    auto it = name_to_id.find(name);
    if (it == name_to_id.end()) {
        return MaybeID{};
    } else {
        return it->second;
    }
}
