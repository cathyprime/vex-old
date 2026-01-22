#pragma once

#include "sdl_wrappers.hh"

namespace display {
    extern Window *window;
    extern Renderer *renderer;

    constexpr s32 start_width = 800;
    constexpr s32 start_height = 600;

    void init();
    void update(char *buffer);
    void present();
    void quit();

} // display
