add_library(vex_types OBJECT)

target_sources(vex_types
    PUBLIC FILE_SET types_module TYPE CXX_MODULES FILES
        types.cc
        fixed_string.cc
        optional.cc
        dynamic_array.cc
        allocator.cc
)

target_link_libraries(vex_types PUBLIC vex_base)

set_target_properties(vex_types PROPERTIES
    CXX_STANDARD 23
    CXX_STANDARD_REQUIRED ON
    CXX_SCAN_FOR_MODULES ON
)
