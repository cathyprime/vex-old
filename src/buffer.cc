module;
#include <string>
#include <vector>
export module vex.buffer;

export namespace vex::buffer {
    struct Buffer {
        std::vector<std::string> contents;
    };
}
