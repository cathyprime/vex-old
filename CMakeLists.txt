cmake_minimum_required(VERSION 3.21)
project(Vex VERSION 0.00 LANGUAGES C CXX)

file(WRITE ${CMAKE_BINARY_DIR}/.gitignore "*\n")

option(BUILD_STATIC "Fetch dependencies if not found locally" OFF)
option(VEX_RELEASE_OPTIMIZED "Enable full release optimizations and stripping" OFF)

set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
set(SDL_TESTS OFF CACHE BOOL "" FORCE)
set(SDL_EXAMPLES OFF CACHE BOOL "" FORCE)

set(VERSION_DEFINE_NAME "VEX_VERSION")
include(cmake/GitHash.cmake)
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
add_dependencies(vex font git_hash)

target_include_directories(vex PRIVATE
    resources/include
    vendor/cat_arena
    ${CMAKE_BINARY_DIR}
)

set_target_properties(vex PROPERTIES
    CXX_STANDARD 23
    CXX_STANDARD_REQUIRED ON
)

target_compile_options(vex PRIVATE
    $<$<CXX_COMPILER_ID:MSVC>:/W4 /FI${CMAKE_CURRENT_SOURCE_DIR}/src/types.hh>
    $<$<NOT:$<CXX_COMPILER_ID:MSVC>>:-Wall -Wextra -include${CMAKE_CURRENT_SOURCE_DIR}/src/types.hh>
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

if(VEX_RELEASE_OPTIMIZED)
    message(STATUS "Vex: full release optimizations enabled")

    include(CheckIPOSupported)
    check_ipo_supported(RESULT ipo_supported)
    if(ipo_supported)
        set_target_properties(vex PROPERTIES
            INTERPROCEDURAL_OPTIMIZATION ON
        )
    endif()

    if(MSVC)
        target_compile_options(vex PRIVATE
            /O2 /DNDEBUG
        )
        target_link_options(vex PRIVATE
            /DEBUG:NONE
        )
    else()
        target_compile_options(vex PRIVATE
            -O2 -DNDEBUG
        )
        target_link_options(vex PRIVATE
            -s
        )
    endif()
endif()
