#pragma once

#include <functional>
#include <string>
#include <vector>
#include <unordered_map>
#include <limits>
#include "optional.hh"

namespace cat {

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
