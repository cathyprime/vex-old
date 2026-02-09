module;
#include <string>
export module vex.os;
import vex.types;

export namespace vex::os {
    std::string get_platform_name();
}
