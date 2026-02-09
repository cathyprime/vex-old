add_library(vex_os_impl OBJECT)
target_sources(vex_os_impl
    PUBLIC FILE_SET os_layer TYPE CXX_MODULES FILES
        src/os/os.cc
)
set_target_properties(vex_os_impl PROPERTIES
    CXX_STANDARD 23
    CXX_STANDARD_REQUIRED ON
    CXX_SCAN_FOR_MODULES ON
)
if (WIN32)
    target_sources(vex_os_impl
        PUBLIC FILE_SET os_layer TYPE CXX_MODULES FILES
            src/os/windows.cc
    )
    message(STATUS "Using Windows platform")
elseif (APPLE)
    target_sources(vex_os_impl
        PUBLIC FILE_SET os_layer TYPE CXX_MODULES FILES
            src/os/macos.cc
    )
    message(STATUS "Using macOS platform")
else() # Linux/Unix
    if (DEFINED ENV{XDG_SESSION_TYPE})
        set(_session_type "$ENV{XDG_SESSION_TYPE}")
    elseif (DEFINED ENV{WAYLAND_DISPLAY})
        set(_session_type "wayland")
    elseif (DEFINED ENV{DISPLAY})
        set(_session_type "x11")
    else()
        set(_session_type "unknown")
    endif()

    if (VEX_LINUX_BACKEND STREQUAL "auto")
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

    if (_backend STREQUAL "wayland")
        target_sources(vex_os_impl
            PUBLIC FILE_SET os_layer TYPE CXX_MODULES FILES
                src/os/linux_wayland.cc
        )
        message(STATUS "Using Linux/Wayland backend")
    elseif (_backend STREQUAL "x11")
        target_sources(vex_os_impl
            PUBLIC FILE_SET os_layer TYPE CXX_MODULES FILES
                src/os/linux_x11.cc
        )
        message(STATUS "Using Unix*/X11 backend")
    else()
        message(FATAL_ERROR "Invalid Unix* backend: ${_backend}")
    endif()

    set(VEX_DETECTED_BACKEND "${_backend}" CACHE INTERNAL "Detected Linux backend")
endif()
