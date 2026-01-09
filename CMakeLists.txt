cmake_minimum_required(VERSION 3.21)
project(vex LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
add_compile_options(
    -Wall
    -Wextra
    -Wshadow
)

if(WIN32)
    add_compile_definitions(WIN32_LEAN_AND_MEAN)
endif()

set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
set(SDL_TESTS OFF CACHE BOOL "" FORCE)
set(SDL_EXAMPLES OFF CACHE BOOL "" FORCE)

add_subdirectory(vendor/SDL)
add_subdirectory(vendor/SDL_ttf)

file(GLOB ALL_SOURCES CONFIGURE_DEPENDS "src/*.cc")

set(SOURCES "")
foreach(f IN LISTS ALL_SOURCES)
    get_filename_component(fname ${f} NAME)
    if(NOT fname STREQUAL "meow.cc")
        list(APPEND SOURCES ${f})
    endif()
endforeach()

add_executable(vex ${SOURCES})

target_include_directories(vex PRIVATE
    vendor/SDL/include
    vendor/SDL_ttf/include
)

target_link_libraries(vex PRIVATE
    SDL3::SDL3
    SDL3_ttf::SDL3_ttf
)

if(UNIX AND NOT WIN32)
    target_link_libraries(vex PRIVATE pthread dl m)
endif()
