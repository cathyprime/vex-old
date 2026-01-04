#include <SDL3/SDL_log.h>
#include <stdio.h>

#include "modes.hh"

void Mode::keypressed(const SDL_KeyboardEvent *ke)
{
    switch (current_mode) {
        case mode_e::Normal: {
            puts("Normal");
            if (ke->key == SDLK_I) {
                SDL_Log("I pressed!");
                current_mode = mode_e::Insert;
            } else {
                SDL_Log("unknown key");
            }
        } break;

        case mode_e::Insert: {
            puts("Insert");
            if (ke->key == SDLK_ESCAPE) {
                SDL_Log("Escape pressed!");
                current_mode = mode_e::Normal;
            } else {
                SDL_Log("unknown key");
            }
        } break;
    }

}
