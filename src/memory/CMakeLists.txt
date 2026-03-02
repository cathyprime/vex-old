add_library(vex_memory OBJECT)

target_sources(vex_memory
    PUBLIC FILE_SET memory_module TYPE CXX_MODULES FILES
        arena.cc
)

set_target_properties(vex_memory PROPERTIES
    CXX_STANDARD 23
    CXX_STANDARD_REQUIRED ON
    CXX_SCAN_FOR_MODULES ON
)

target_link_libraries(vex_memory PUBLIC vex_types vex_os)
