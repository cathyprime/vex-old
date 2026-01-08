#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <SDL3/SDL.h>
#include <SDL3/SDL_log.h>
#include <SDL3/SDL_init.h>
#include <SDL3/SDL_video.h>
#include <SDL3/SDL_render.h>
#include <SDL3/SDL_events.h>
#include <SDL3/SDL_keyboard.h>
#include <SDL3_ttf/SDL_ttf.h>

#include "sdl_wrappers.hh"
#include "modes.hh"
#include "input.hh"

template<typename T>
T check_sdl(T arg)
{
    if (!arg) {
        SDL_Log("SDL Error: %s\n", SDL_GetError());
        exit(1);
    }
    return arg;
}

int main()
{
    char buffer[1024] = "bogus amogus";
    // size_t buffer_idx = strlen(buffer);

    {
        auto keycode = SDL_GetKeyFromName("ł");
        SDL_Log("keycode: %#010x", keycode);
        SDL_Log("name: `%s`", SDL_GetKeyName(keycode));
        SDL_Keymod keymod = SDL_KMOD_MODE;
        auto scancode = SDL_GetScancodeFromKey(keycode, &keymod);
        SDL_Log("scancode: `%s`", SDL_GetScancodeName(scancode));
    }

    check_sdl(SDL_Init(SDL_INIT_VIDEO | SDL_INIT_EVENTS));
    check_sdl(TTF_Init());

    Window window{
        "vex",
        800,
        600,
        SDL_WINDOW_RESIZABLE,
    };

    Renderer renderer(window);
    Mode editor_mode;
    editor_mode.window = &window;

    bool quit = false;
    bool needs_redraw = true;

    TTF_Font *font = check_sdl(TTF_OpenFont("assets/Iosevka-Regular.ttc", 24));

    // bool once = true;
    SDL_StartTextInput(window);
    while (!quit) {
        SDL_Event event = {};

        bool done = true;
        bool skip_text = true;
        bool was_keypressed = false;

        Keycode code;

        do {
            check_sdl(SDL_WaitEvent(&event));
            switch (event.type) {
                case SDL_EVENT_QUIT:
                    quit = true;
                    break;

                case SDL_EVENT_KEY_DOWN: {
                    was_keypressed = true;
                    SDL_KeyboardEvent *ke = &event.key;
                    print(ke);
                    if (needs_textinput(ke)) {
                        skip_text = false;
                        done = false;
                    } else {
                        code.ch.as_keycode = ke->key;
                        code.ch.is_keycode = true;
                    }
                    code.mod = ke->mod;
                    needs_redraw = true;
                } break;

                case SDL_EVENT_TEXT_INPUT: {
                    if (skip_text) break;
                    skip_text = true;
                    done = true;
                    strcpy(code.ch.as_string, event.text.text);
                    code.ch.is_keycode = false;
                    needs_redraw = true;
                } break;

                case SDL_EVENT_WINDOW_EXPOSED:
                case SDL_EVENT_WINDOW_RESIZED:
                case SDL_EVENT_WINDOW_SHOWN:
                case SDL_EVENT_WINDOW_MOVED:
                case SDL_EVENT_WINDOW_RESTORED:
                    needs_redraw = true;
                    break;
            }
        } while(!done);

        if (was_keypressed) print(code);

        if (needs_redraw) {
            SDL_SetRenderDrawColor(renderer, 0xff, 0xff, 0xff, 255);
            SDL_RenderClear(renderer);

            SDL_Color color = {0, 0, 0, 255};
            SDL_Surface *text_surface = TTF_RenderText_Blended(font, buffer, strlen(buffer), color);
            SDL_Texture *text_texture = SDL_CreateTextureFromSurface(renderer, text_surface);
            SDL_DestroySurface(text_surface);

            SDL_FRect dstrect = { 10, 0, static_cast<float>(10 * strlen(buffer)), 25 };
            SDL_FRect cursor  = { 10 + static_cast<float>(10 * strlen(buffer)), 0, 10, 25 };
            SDL_RenderTexture(renderer, text_texture, NULL, &dstrect);
            SDL_SetRenderDrawColor(renderer, 0, 0, 0, 255);
            SDL_RenderFillRect(renderer, &cursor);
            SDL_RenderPresent(renderer);
            needs_redraw = false;
        }
    }

    TTF_CloseFont(font);
    TTF_Quit();
    SDL_Quit();
}
