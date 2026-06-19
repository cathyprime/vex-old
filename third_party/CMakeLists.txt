cmake_minimum_required(VERSION 3.24)
project(vex_third_party LANGUAGES C CXX)

include(FetchContent)

FetchContent_Declare(
    SDL3
    GIT_REPOSITORY https://github.com/libsdl-org/SDL.git
    GIT_TAG        release-3.4.4
    GIT_SHALLOW    TRUE
)

set(SDL_SHARED OFF CACHE BOOL "" FORCE)
set(SDL_STATIC ON  CACHE BOOL "" FORCE)
set(SDL_TEST   OFF CACHE BOOL "" FORCE)

FetchContent_MakeAvailable(SDL3)

find_package(Vulkan  REQUIRED)
find_package(Freetype REQUIRED)

set(VEX_LIB_OUTPUT_DIR "${CMAKE_SOURCE_DIR}/../build")

set_target_properties(SDL3-static PROPERTIES
    ARCHIVE_OUTPUT_DIRECTORY "$<1:${VEX_LIB_OUTPUT_DIR}>"
)

add_library(sdl3_main STATIC sdl3_main.c)

target_link_libraries(sdl3_main PUBLIC SDL3::SDL3-static)

set_target_properties(sdl3_main PROPERTIES
    ARCHIVE_OUTPUT_DIRECTORY "$<1:${VEX_LIB_OUTPUT_DIR}>"
)
