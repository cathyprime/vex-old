#include "registry.hh"
#include <assert.h>

cat::Registry cat::command_registry;

cat::ComamndID cat::Registry::register_command(cat::Command &&cmd)
{
    ComamndID id = commands.size();
    assert(id != InvalidID && "Too many commands!");
    name_to_id.emplace(cmd.name, id);
    commands.push_back(std::move(cmd));
    return id;
}

const cat::Command *cat::Registry::find(std::string name)
{
    auto it = name_to_id.find(name);
    if (it == name_to_id.end()) {
        return nullptr;
    } else {
        return &commands[it->second];
    }
}

cat::Registry::MaybeID cat::Registry::find_id(std::string name)
{
    auto it = name_to_id.find(name);
    if (it == name_to_id.end()) {
        return MaybeID{};
    } else {
        return it->second;
    }
}
