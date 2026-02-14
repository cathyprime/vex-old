add_library(vex_fatal OBJECT)

target_sources(vex_fatal
    PUBLIC FILE_SET fatal_module TYPE CXX_MODULES FILES
        fatal.cc
)

set_target_properties(vex_fatal PROPERTIES
    CXX_STANDARD 23
    CXX_STANDARD_REQUIRED ON
    CXX_SCAN_FOR_MODULES ON
)
