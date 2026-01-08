#include <SDL3/SDL_log.h>

#include "modes.hh"

bool Mode::keypressed(const SDL_KeyboardEvent *ke,
                      size_t &idx,
                      char *buffer)
{
    switch (current_mode) {
        case mode_e::Normal: {
            // SDL_Log("Normal");
            if (ke->key == SDLK_I) {
                // SDL_Log("I pressed!");
                // if (window) SDL_StartTextInput(window->window);
                current_mode = mode_e::Insert;
                return true;
            }
        } break;

        case mode_e::Insert: {
            // SDL_Log("Insert");
            if (ke->key == SDLK_ESCAPE) {
                // SDL_Log("Escape pressed!");
                // if (window) SDL_StopTextInput(window->window);
                current_mode = mode_e::Normal;
                return true;
            }

            if (ke->key == SDLK_BACKSPACE) {
                if (idx >= 1) buffer[--idx] = '\0';
                return true;
            }
        } break;
    }

    return false;
}
