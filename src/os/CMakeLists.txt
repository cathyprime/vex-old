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

function(os_linux)
    find_package(PkgConfig REQUIRED)
    pkg_check_modules(XKB REQUIRED xkbcommon xkbcommon-x11)
    pkg_check_modules(XCB REQUIRED xcb)
    target_link_libraries(vex_os PRIVATE ${XKB_LIBRARIES} ${XCB_LIBRARIES})
    target_include_directories(vex_os PRIVATE ${XKB_INCLUDE_DIRS} ${XCB_INCLUDE_DIRS})
    target_sources(vex_os PRIVATE linux.cc)
endfunction()

function(os_windows)
    target_sources(vex_os PRIVATE windows.cc)
endfunction()

function(os_macos)
    target_sources(vex_os PRIVATE macos.cc)
endfunction()

per_os(os_linux os_windows os_macos)
