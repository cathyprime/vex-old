cmake_minimum_required(VERSION 3.21)
project(vex LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
set(SDL_TESTS OFF CACHE BOOL "" FORCE)
set(SDL_EXAMPLES OFF CACHE BOOL "" FORCE)

add_subdirectory(vendor/SDL)
add_subdirectory(vendor/SDL_ttf)

include(cmake/Font.cmake)
file(GLOB SOURCES CONFIGURE_DEPENDS
    "src/*.cc"
)
list(APPEND SOURCES "${GENERATED_FONT_C}")

add_executable(vex ${SOURCES})
add_dependencies(vex font)

target_include_directories(vex PRIVATE
    resources/include
    vendor/SDL/include
    vendor/SDL_ttf/include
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
