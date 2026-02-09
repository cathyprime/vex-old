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
include(cmake/GitHash.cmake)
include(cmake/Font.cmake)

include(FetchContent)
FetchContent_Declare(
    cat_arena
    GIT_REPOSITORY https://codeberg.org/cathy64_t/cat_arena
    GIT_TAG        5e69372e6912aef46adb7e4ed32abf4dc65e2f83
)
FetchContent_MakeAvailable(cat_arena)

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

file(GLOB MODULE_SOURCES CONFIGURE_DEPENDS "src/*.cc")
list(REMOVE_ITEM MODULE_SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/src/main.cc")

set(SOURCES
    src/main.cc
    ${GENERATED_FONT_C}
    ${cat_arena_SOURCE_DIR}/cat_arena.hh
)

set_source_files_properties("${GENERATED_FONT_C}" PROPERTIES
    LANGUAGE C
    CXX_SCAN_FOR_MODULES OFF
)

set_source_files_properties(${cat_arena_SOURCE_DIR}/cat_arena.hh PROPERTIES
    LANGUAGE CXX
    COMPILE_DEFINITIONS "CAT_ARENA_IMPL"
    CXX_SCAN_FOR_MODULES OFF
)

if (NOT MSVC)
    set_source_files_properties(${cat_arena_SOURCE_DIR}/cat_arena.hh PROPERTIES
	COMPILE_FLAGS "-Wno-pragma-once-outside-header")
else()
    set_source_files_properties(${cat_arena_SOURCE_DIR}/cat_arena.hh PROPERTIES
    COMPILE_FLAGS "/W0")
endif()

add_executable(vex ${SOURCES})
add_dependencies(vex font git_hash vex_os_impl)
target_sources(vex
    PUBLIC
        FILE_SET CXX_MODULES FILES
        ${MODULE_SOURCES}
)

include(cmake/OS.cmake)
target_link_libraries(vex PRIVATE vex_os_impl)

target_include_directories(vex PRIVATE
    include
    ${cat_arena_SOURCE_DIR}
    ${CMAKE_BINARY_DIR}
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
