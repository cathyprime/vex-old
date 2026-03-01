add_library(vex_base OBJECT)

target_sources(vex_base
    PUBLIC FILE_SET base_module TYPE CXX_MODULES FILES
        base.cc
)

set_target_properties(vex_base PROPERTIES
    CXX_STANDARD 23
    CXX_STANDARD_REQUIRED ON
    CXX_SCAN_FOR_MODULES ON
)
