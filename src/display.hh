#pragma once

#include "sdl_wrappers.hh"

namespace display {
    extern Window *window;
    extern Renderer *renderer;

    void init();
    void update(char *buffer);
    void present(size_t len);
    void quit();
} // display
