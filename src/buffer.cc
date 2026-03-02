module;
#include <string>
#include <vector>
export module vex.buffer;

export namespace vex::buffer {
    struct Buffer {
        // will be replaced later on with piece table
        std::vector<std::string> contents;
    };
}
