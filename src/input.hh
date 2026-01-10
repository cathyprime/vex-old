#pragma once
#include <SDL3/SDL_events.h>

struct Keycode {
    SDL_Keycode key{};
    SDL_Keymod mod{};

    void print() const;
};

bool is_command(Keycode &kc);
