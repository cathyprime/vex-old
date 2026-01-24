cmake_minimum_required(VERSION 3.21)
project(vex VERSION 0.00 LANGUAGES C CXX)

file(WRITE ${CMAKE_BINARY_DIR}/.gitignore "*\n")

execute_process(
    COMMAND git rev-parse --short HEAD
    WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}
    OUTPUT_VARIABLE GIT_HASH
    OUTPUT_STRIP_TRAILING_WHITESPACE
)

option(BUILD_STATIC "Fetch dependencies if not found locally" OFF)

set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
set(SDL_TESTS OFF CACHE BOOL "" FORCE)
set(SDL_EXAMPLES OFF CACHE BOOL "" FORCE)

include(cmake/Font.cmake)
include(cmake/GetSubmodules.cmake)
include(cmake/FindOrFetch.cmake)
find_or_fetch(SDL3 vendor/SDL https://github.com/libsdl-org/SDL.git main)
find_or_fetch(SDL3_ttf vendor/SDL_ttf https://github.com/libsdl-org/SDL_ttf.git main)

file(GLOB SOURCES CONFIGURE_DEPENDS
    "src/*.cc"
)
list(APPEND SOURCES "${GENERATED_FONT_C}")
list(APPEND SOURCES "vendor/cat_arena/cat_arena.hh")
set_source_files_properties(vendor/cat_arena/cat_arena.hh PROPERTIES
    LANGUAGE CXX
    COMPILE_DEFINITIONS "CAT_ARENA_IMPL"
    COMPILE_FLAGS "-Wno-pragma-once-outside-header"
)

add_executable(vex ${SOURCES} ${GENERATED_FONT_C})
add_dependencies(vex font)

target_include_directories(vex PRIVATE
    resources/include
    vendor/cat_arena
)

set_target_properties(vex PROPERTIES
    CXX_STANDARD 23
    CXX_STANDARD_REQUIRED ON
)

target_compile_options(vex PRIVATE
    $<$<CXX_COMPILER_ID:MSVC>:/W4 /FI${CMAKE_CURRENT_SOURCE_DIR}/src/types.hh>
    $<$<NOT:$<CXX_COMPILER_ID:MSVC>>:-Wall -Wextra -include${CMAKE_CURRENT_SOURCE_DIR}/src/types.hh>
)

target_compile_definitions(vex PRIVATE
    VEX_VERSION="v${PROJECT_VERSION}-${GIT_HASH}"
)

if(NOT MSVC)
    target_compile_options(vex PRIVATE $<$<CONFIG:Release>:-O2>)
endif()

target_link_libraries(vex PRIVATE
    SDL3::SDL3
    SDL3_ttf::SDL3_ttf
    $<$<PLATFORM_ID:Linux>:pthread>
    $<$<PLATFORM_ID:Linux>:dl>
    $<$<PLATFORM_ID:Linux>:m>
)
