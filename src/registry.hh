#pragma once

#include <functional>
#include <string>
#include <vector>
#include <unordered_map>
#include <stdint.h>
#include <limits>
#include "optional.hh"

namespace cat {

    using ComamndID = uint32_t;

    struct Command {
        std::string name;
        std::string description;
        std::function<void()> run;
    };

    struct Registry {

        constexpr static ComamndID InvalidID = std::numeric_limits<ComamndID>::max();

        ComamndID register_command(Command &&cmd);
        const Command *find(std::string name);

        using MaybeID = Optional<ComamndID, InvalidID>;
        MaybeID find_id(std::string name);

    private:
        std::vector<Command> commands;
        std::unordered_map<std::string, ComamndID> name_to_id;
    };

    extern Registry command_registry;

}
