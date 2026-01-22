cmake_minimum_required(VERSION 3.21)
project(vex LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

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

if(MSVC)
    set(DEBUG_FLAGS /Od /Z7 /W4 /DEBUG)
    set(RELEASE_FLAGS /O2 /Ob2 /DNDEBUG)
else()
    set(DEBUG_FLAGS -O0 -ggdb -Wall -Wextra -Wshadow)
    set(RELEASE_FLAGS -Oz -march=native)
endif()
target_compile_options(vex PRIVATE
    $<$<CONFIG:Debug>:${DEBUG_FLAGS}>
    $<$<CONFIG:RelWithDebInfo>:${DEBUG_FLAGS}>
    $<$<CONFIG:Release>:${RELEASE_FLAGS}>
    $<$<NOT:$<CXX_COMPILER_ID:MSVC>>:-include${CMAKE_CURRENT_SOURCE_DIR}/src/types.hh>
    $<$<CXX_COMPILER_ID:MSVC>:/FI${CMAKE_CURRENT_SOURCE_DIR}/src/types.hh>
)

target_compile_definitions(vex PRIVATE
    $<$<PLATFORM_ID:Windows>:WIN32_LEAN_AND_MEAN>
    $<$<CONFIG:Debug>:DEBUG>
    $<$<CONFIG:RelWithDebInfo>:DEBUG>
    $<$<CONFIG:Release>:NDEBUG>
)

target_link_libraries(vex PRIVATE
    SDL3::SDL3
    SDL3_ttf::SDL3_ttf
    $<$<PLATFORM_ID:Linux>:pthread>
    $<$<PLATFORM_ID:Linux>:dl>
    $<$<PLATFORM_ID:Linux>:m>
)

target_link_options(vex PRIVATE
    $<$<CONFIG:Release>:-s>
)
