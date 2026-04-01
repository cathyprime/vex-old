cmake_minimum_required(VERSION 3.24)
project(vex_third_party LANGUAGES C CXX)

include(FetchContent)

# ── SDL3 ──────────────────────────────────────────────────────────────────────
FetchContent_Declare(
    SDL3
    GIT_REPOSITORY https://github.com/libsdl-org/SDL.git
    GIT_TAG        release-3.4.2
    GIT_SHALLOW    TRUE
)

set(SDL_SHARED OFF CACHE BOOL "" FORCE)
set(SDL_STATIC ON  CACHE BOOL "" FORCE)
set(SDL_TEST   OFF CACHE BOOL "" FORCE)

# ── cimgui ────────────────────────────────────────────────────────────────────
FetchContent_Declare(
    cimgui
    GIT_REPOSITORY  https://github.com/cimgui/cimgui.git
    GIT_TAG         1.92.6
    GIT_SUBMODULES  "imgui"
)

FetchContent_MakeAvailable(SDL3 cimgui)

find_package(Vulkan  REQUIRED)
find_package(Freetype REQUIRED)

set(VEX_LIB_OUTPUT_DIR "${CMAKE_SOURCE_DIR}/../build")

set_target_properties(SDL3-static PROPERTIES
    ARCHIVE_OUTPUT_DIRECTORY "$<1:${VEX_LIB_OUTPUT_DIR}>"
)

add_library(cimgui_static STATIC
    ${cimgui_SOURCE_DIR}/cimgui.cpp
    ${cimgui_SOURCE_DIR}/imgui/imgui.cpp
    ${cimgui_SOURCE_DIR}/imgui/imgui_demo.cpp
    ${cimgui_SOURCE_DIR}/imgui/imgui_draw.cpp
    ${cimgui_SOURCE_DIR}/imgui/imgui_tables.cpp
    ${cimgui_SOURCE_DIR}/imgui/imgui_widgets.cpp
    ${cimgui_SOURCE_DIR}/imgui/backends/imgui_impl_sdl3.cpp
    ${cimgui_SOURCE_DIR}/imgui/backends/imgui_impl_vulkan.cpp
    ${cimgui_SOURCE_DIR}/imgui/misc/freetype/imgui_freetype.cpp
)

target_compile_features(cimgui_static PUBLIC cxx_std_17)

target_compile_definitions(cimgui_static PUBLIC
    CIMGUI_USE_SDL3
    CIMGUI_USE_VULKAN
    IMGUI_ENABLE_FREETYPE
    IMGUI_ENABLE_STB_TRUETYPE
    IMGUI_DISABLE_STB_TRUETYPE_IMPLEMENTATION
)

target_include_directories(cimgui_static PUBLIC
    ${cimgui_SOURCE_DIR}
    ${cimgui_SOURCE_DIR}/imgui
    ${cimgui_SOURCE_DIR}/imgui/backends
    ${cimgui_SOURCE_DIR}/imgui/misc/freetype
    ${FREETYPE_INCLUDE_DIRS}
)

set_target_properties(cimgui_static PROPERTIES
    ARCHIVE_OUTPUT_DIRECTORY "$<1:${VEX_LIB_OUTPUT_DIR}>"
)

target_link_libraries(cimgui_static PUBLIC
    SDL3::SDL3-static
    Vulkan::Vulkan
    Freetype::Freetype
)

# ── sdl3_main ─────────────────────────────────────────────────────────────────
add_library(sdl3_main STATIC sdl3_main.c)

target_link_libraries(sdl3_main PUBLIC SDL3::SDL3-static)

set_target_properties(sdl3_main PROPERTIES
    ARCHIVE_OUTPUT_DIRECTORY "$<1:${VEX_LIB_OUTPUT_DIR}>"
)
