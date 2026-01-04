#pragma once

#include <SDL3/SDL_events.h>
#include "sdl_wrappers.hh"

enum class mode_e : uint8_t {
    Normal,
    Insert
};

struct Mode {
    mode_e current_mode{ mode_e::Normal };
    Window *window{ nullptr };

    void keypressed(const SDL_KeyboardEvent *ke,
                    size_t &idx,
                    char *buffer);
};
