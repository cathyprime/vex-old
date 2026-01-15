#pragma once

#include "sdl_wrappers.hh"

namespace display {
    extern Window *window;
    extern Renderer *renderer;

    constexpr int start_width = 800;
    constexpr int start_height = 600;

    void init();
    void update(char *buffer);
    void present(size_t len);
    void quit();

} // display
