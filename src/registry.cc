#include "registry.hh"
#include <assert.h>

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
