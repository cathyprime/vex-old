cmake_minimum_required(VERSION 4.2)
project(Vex VERSION 0.00 LANGUAGES C CXX)

file(WRITE ${CMAKE_BINARY_DIR}/.gitignore "*\n")
option(BUILD_STATIC "Compile statically" OFF)

set(VEX_LINUX_BACKEND "auto" CACHE STRING
    "Choose the Linux display server backend: auto (detect from session), x11, or wayland")
set_property(CACHE VEX_LINUX_BACKEND PROPERTY STRINGS auto x11 wayland)

if(NOT VEX_LINUX_BACKEND MATCHES "^(auto|x11|wayland)$")
    message(FATAL_ERROR
        "Invalid VEX_LINUX_BACKEND value: '${VEX_LINUX_BACKEND}'\n"
        "Valid options are: auto, x11, wayland")
endif()

set(VERSION_DEFINE_NAME "VEX_VERSION")
include(cmake/OSDetect.cmake)
include(cmake/GitHash.cmake)
include(cmake/Font.cmake)

find_package(OpenGL REQUIRED)
find_package(glfw3 3.4)
if(NOT glfw3_FOUND)
    message(STATUS "GLFW 3.4 not found, downloading...")
    FetchContent_Declare(
        glfw
        GIT_REPOSITORY https://github.com/glfw/glfw.git
        GIT_TAG        3.4
    )
    FetchContent_MakeAvailable(glfw)
else()
    message(STATUS "Using system GLFW 3.4")
endif()

include(FetchContent)
FetchContent_Declare(
    imgui
    GIT_REPOSITORY https://github.com/ocornut/imgui
    GIT_TAG        docking
)
FetchContent_MakeAvailable(imgui)

set_source_files_properties("${GENERATED_FONT_C}" PROPERTIES
    LANGUAGE C
    CXX_SCAN_FOR_MODULES OFF
)

add_executable(vex)
add_dependencies(vex font git_hash)
target_sources(vex
    PRIVATE
        src/main.cc ${GENERATED_FONT_C}
        ${imgui_SOURCE_DIR}/imgui.cpp
        ${imgui_SOURCE_DIR}/imgui_draw.cpp
        ${imgui_SOURCE_DIR}/imgui_tables.cpp
        ${imgui_SOURCE_DIR}/imgui_widgets.cpp
        ${imgui_SOURCE_DIR}/backends/imgui_impl_glfw.cpp
        ${imgui_SOURCE_DIR}/backends/imgui_impl_opengl3.cpp
    PRIVATE
        FILE_SET CXX_MODULES FILES
        src/input.cc src/registry.cc
        src/utils.cc src/display.cc src/ui.cc
)

add_subdirectory(src/types)
add_subdirectory(src/os)
add_subdirectory(src/fatal)
target_link_libraries(vex PRIVATE vex_types vex_os vex_fatal)

target_include_directories(vex PRIVATE
    include
    ${CMAKE_BINARY_DIR}
    ${imgui_SOURCE_DIR}
    ${imgui_SOURCE_DIR}/backends
)

set_target_properties(vex PROPERTIES
    CXX_STANDARD 23
    CXX_STANDARD_REQUIRED ON
    CXX_SCAN_FOR_MODULES ON
)

if(MSVC)
    target_compile_options(vex PRIVATE
        $<$<CONFIG:Debug>:/W4>
        $<$<CONFIG:Release>:/W2 /WX>
    )
else()
    target_compile_options(vex PRIVATE
        $<$<CONFIG:Debug>:-Wall -Wextra -Wpedantic>
        $<$<CONFIG:Release>:-w -Werror>
    )
endif()

target_link_libraries(vex PRIVATE
    OpenGL::GL
    glfw
)

if (UNIX)
    target_link_libraries(vex PRIVATE pthread dl m)
endif()

include(CheckIPOSupported)
check_ipo_supported(RESULT ipo_supported)
if(ipo_supported)
    set_target_properties(vex PROPERTIES
        INTERPROCEDURAL_OPTIMIZATION_RELEASE ON
    )
endif()

if(NOT MSVC)
    target_link_options(vex PRIVATE
        $<$<CONFIG:Release>:-s>
    )
else()
    target_link_options(vex PRIVATE
        $<$<CONFIG:Release>:/DEBUG:NONE>
    )
endif()
