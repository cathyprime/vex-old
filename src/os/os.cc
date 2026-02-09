module;
#include <string>
export module vex.os;
export import :platform;

export namespace vex::os {
    std::string get_platform_name() {
        return plat_name();
    }
}
