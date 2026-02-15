add_library(vex_os OBJECT)

target_sources(vex_os
    PUBLIC FILE_SET os_layer TYPE CXX_MODULES FILES
        os.cc
)
set_target_properties(vex_os PROPERTIES
    CXX_STANDARD 23
    CXX_STANDARD_REQUIRED ON
    CXX_SCAN_FOR_MODULES ON
)
target_link_libraries(vex_os PUBLIC vex_types vex_fatal PRIVATE glfw)

if (VEX_OS_PLATFORM STREQUAL "Linux/wayland")
    find_package(PkgConfig REQUIRED)
    pkg_check_modules(XKB REQUIRED xkbcommon)
    target_link_libraries(vex_os PRIVATE ${XKB_LIBRARIES})
    target_include_directories(vex_os PRIVATE ${XKB_INCLUDE_DIRS})
    target_sources(vex_os PRIVATE linux_wayland.cc)
endif()

if (VEX_OS_PLATFORM STREQUAL "Linux/x11")
    target_sources(vex_os PRIVATE linux_x11.cc)
endif()

if (VEX_OS_PLATFORM STREQUAL "Windows")
    target_sources(vex_os PRIVATE windows.cc)
endif()

if (VEX_OS_PLATFORM STREQUAL "macOS")
    target_sources(vex_os PRIVATE macos.cc)
endif()
