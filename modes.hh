#pragma once

#include <SDL3/SDL_events.h>

enum class mode_e : uint8_t {
    Normal,
    Insert
};

struct Mode {
    mode_e current_mode;

    void keypressed(const SDL_KeyboardEvent *ke);
};
