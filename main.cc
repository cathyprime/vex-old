#include <stdio.h>
#include <stdlib.h>
#include <SDL3/SDL.h>
#include <SDL3/SDL_log.h>
#include <SDL3/SDL_init.h>
#include <SDL3/SDL_video.h>
#include <SDL3/SDL_render.h>
#include <SDL3/SDL_events.h>

#include "sdl_wrappers.hh"
#include "modes.hh"

template<typename T>
T check_sdl(T arg)
{
    if (!arg) {
        fprintf(stderr, "SDL Error: %s\n", SDL_GetError());
        exit(1);
    }
    return arg;
}

int main()
{
    check_sdl(SDL_Init(SDL_INIT_VIDEO | SDL_INIT_EVENTS));

    Mode editor_mode;

    Window window{
        "vex",
        1920,
        1080,
        SDL_WINDOW_RESIZABLE | SDL_WINDOW_MAXIMIZED,
    };
    Renderer renderer(window, "software");

    bool quit = false;
    while (!quit) {
        SDL_Event event = {};
        if (SDL_WaitEvent(&event)) {
            switch (event.type) {
                case SDL_EVENT_QUIT:
                    quit = true;
                    break;

                case SDL_EVENT_KEY_DOWN: {
                    SDL_KeyboardEvent *ke = &event.key;
                    editor_mode.keypressed(ke);
                } break;

                case SDL_EVENT_TEXT_INPUT:
                    break;
            }
        }

        SDL_SetRenderDrawColor(renderer, 0xff, 0xff, 0xff, 255);
        SDL_RenderClear(renderer);
        SDL_RenderPresent(renderer);
    }

    SDL_Quit();
}
