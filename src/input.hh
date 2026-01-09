#pragma once
#include <SDL3/SDL_events.h>

struct UnicodeChar {
    union {
        char as_string[4];
        uint32_t as_keycode;
    };
    bool is_keycode;
};

struct Keycode {
    UnicodeChar ch{};
    SDL_Keymod mod{};
};

bool needs_textinput(SDL_KeyboardEvent *ke);
void print(SDL_KeyboardEvent *ke);
void print(Keycode &kc);
