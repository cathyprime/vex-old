add_library(vex_os_impl OBJECT)

target_sources(vex_os_impl
    PUBLIC FILE_SET os_layer TYPE CXX_MODULES FILES
        os.cc
)
set_target_properties(vex_os_impl PROPERTIES
    CXX_STANDARD 23
    CXX_STANDARD_REQUIRED ON
    CXX_SCAN_FOR_MODULES ON
)
target_link_libraries(vex_os_impl PUBLIC vex_types PRIVATE glfw)

macro(win_impl)
    target_sources(vex_os_impl PRIVATE windows.cc)
    message(STATUS "Using Windows platform")
endmacro()

macro(macos_impl)
    target_sources(vex_os_impl PRIVATE macos.cc)
    message(STATUS "Using macOS platform")
endmacro()

macro(linux_impl backend)
    if(${backend} STREQUAL "wayland")
        find_package(PkgConfig REQUIRED)
        pkg_check_modules(XKB REQUIRED xkbcommon)
        target_link_libraries(vex_os_impl PRIVATE ${XKB_LIBRARIES})
        target_include_directories(vex_os_impl PRIVATE ${XKB_INCLUDE_DIRS})
        target_sources(vex_os_impl PRIVATE linux_wayland.cc)
        message(STATUS "Using Linux/Wayland backend")
    elseif(${backend} STREQUAL "x11")
        target_sources(vex_os_impl PRIVATE linux_x11.cc)
        message(STATUS "Using Unix*/X11 backend")
    endif()
endmacro()

if (WIN32)
    win_impl()
elseif (APPLE)
    macos_impl()
else() # Linux/Unix
    if (VEX_LINUX_BACKEND STREQUAL "auto")
        if (DEFINED ENV{XDG_SESSION_TYPE})
            set(_session_type "$ENV{XDG_SESSION_TYPE}")
        elseif (DEFINED ENV{WAYLAND_DISPLAY})
            set(_session_type "wayland")
        elseif (DEFINED ENV{DISPLAY})
            set(_session_type "x11")
        else()
            set(_session_type "unknown")
        endif()

        if (_session_type STREQUAL "wayland")
            set(_backend "wayland")
        elseif (_session_type STREQUAL "x11")
            set(_backend "x11")
        else()
            message(FATAL_ERROR
                "Could not auto-detect display server type.\n"
                "Please specify manually with -DVEX_LINUX_BACKEND=x11 or -DVEX_LINUX_BACKEND=wayland")
        endif()
    else()
        set(_backend "${VEX_LINUX_BACKEND}")
    endif()

    if (NOT _backend STREQUAL "wayland" AND NOT _backend STREQUAL "x11")
        message(FATAL_ERROR "Invalid Unix* backend: ${_backend}")
    endif()

    linux_impl(_backend)

    set(VEX_DETECTED_BACKEND "${_backend}" CACHE INTERNAL "Detected Linux backend")
endif()
