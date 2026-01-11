cmake_minimum_required(VERSION 3.21)
project(vex LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
set(SDL_TESTS OFF CACHE BOOL "" FORCE)
set(SDL_EXAMPLES OFF CACHE BOOL "" FORCE)

add_subdirectory(vendor/SDL)
add_subdirectory(vendor/SDL_ttf)

file(GLOB SOURCES CONFIGURE_DEPENDS
    "src/*.cc"
    "resources/*.c"
)

add_executable(vex ${SOURCES})

set(FONT_URL
    "https://github.com/be5invis/Iosevka/releases/download/v34.0.0/PkgTTC-Iosevka-34.0.0.zip"
)

set(FONT_DOWNLOAD_PATH
    "${CMAKE_BINARY_DIR}/assets/PkgTTC-Iosevka-34.0.0.zip"
)

file(DOWNLOAD
    "${FONT_URL}"
    "${FONT_DOWNLOAD_PATH}"
    STATUS DOWNLOAD_STATUS
    LOG DOWNLOAD_LOG
    SHOW_PROGRESS
)

list(GET DOWNLOAD_STATUS 0 DOWNLOAD_CODE)

target_include_directories(vex PRIVATE
    resources
    vendor/SDL/include
    vendor/SDL_ttf/include
    vendor/cat_arena
)

set(DEBUG_FLAGS -Og -ggdb -Wall -Wextra -Wshadow)
set(RELEASE_FLAGS -Oz -march=native)
target_compile_options(vex PRIVATE
    $<$<CONFIG:Debug>:${DEBUG_FLAGS}>
    $<$<CONFIG:RelWithDebInfo>:${DEBUG_FLAGS}>
    $<$<CONFIG:Release>:${RELEASE_FLAGS}>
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
