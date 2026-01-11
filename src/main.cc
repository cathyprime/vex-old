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

#include <iosevka.h>

#include "sdl_wrappers.hh"
#include "input.hh"
#include "registry.hh"

char buffer[1024];
size_t buffer_idx = 0;
TTF_Font *font;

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
    cat::command_registry.register_command({
        .name = "hello-world",
        .description = "print hello world in stdout",
        .run = []() {
            SDL_Log("Hello, World!");
        }
    });

    memset(buffer, 0, 1024);

    check_sdl(SDL_Init(SDL_INIT_VIDEO | SDL_INIT_EVENTS));
    check_sdl(TTF_Init());

    Window window{
        "vex",
        800,
        600,
        SDL_WINDOW_RESIZABLE,
    };

    Renderer renderer(window);

    bool quit = false;
    bool needs_redraw = true;

    SDL_IOStream *font_stream = SDL_IOFromConstMem(Iosevka_Regular_ttc, Iosevka_Regular_ttc_len);

    font = check_sdl(TTF_OpenFontIO(font_stream, true, 24));

    SDL_StartTextInput(window);
    while (!quit) {
        SDL_Event event = {};

        bool ignore_input = false;
        Keycode code;

        check_sdl(SDL_WaitEvent(&event));
        switch (event.type) {
            case SDL_EVENT_QUIT:
                quit = true;
                break;

            case SDL_EVENT_KEY_DOWN: {
                ignore_input = false;
                needs_redraw = true;
                SDL_KeyboardEvent *ke = &event.key;
                code.key = ke->key;
                code.mod = ke->mod;
                ignore_input = is_command(code);

                if (code.key == SDLK_X && code.mod & SDL_KMOD_CTRL) {
                    if (auto cmd = cat::command_registry.find("hello-world")) {
                        cmd->run();
                    }
                }

                if (ignore_input) code.print();
            } break;

            case SDL_EVENT_TEXT_INPUT: {
                if (ignore_input) {
                    ignore_input = false;
                    break;
                }
                strcpy(&buffer[buffer_idx], event.text.text);
                buffer_idx += strlen(event.text.text);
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

        if (needs_redraw) {
            SDL_SetRenderDrawColor(renderer, 0xff, 0xff, 0xff, 255);
            SDL_RenderClear(renderer);

            SDL_Color color = {0, 0, 0, 255};
            SDL_Surface *text_surface = TTF_RenderText_Blended(font, buffer, 0, color);
            SDL_Texture *text_texture = nullptr;
            if (text_surface)
                text_texture = SDL_CreateTextureFromSurface(renderer, text_surface);

            if (text_surface)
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
