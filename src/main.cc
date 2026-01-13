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

#include "sdl_wrappers.hh"
#include "input.hh"
#include "registry.hh"
#include "display.hh"

char buffer[1024];
size_t buffer_idx = 0;

#define SDL_MAIN_USE_CALLBACKS
#include <SDL3/SDL_main.h>

#define unused (void)

template<typename T>
T check_sdl(T arg)
{
    if (!arg) {
        SDL_Log("SDL Error: %s\n", SDL_GetError());
        exit(1);
    }
    return arg;
}

SDL_AppResult SDL_AppInit(void **appstate, int argc, char **argv)
{
    unused argc;
    unused argv;
    static bool needs_redraw = false;

    cat::command_registry.register_command({
        .name = "hello-world",
        .description = "print hello world in stdout",
        .run = []() {
            SDL_Log("Hello, World!");
        }
    });

    memset(buffer, 0, 1024);

    check_sdl(SDL_Init(SDL_INIT_VIDEO | SDL_INIT_EVENTS));

    display::init();

    *appstate = &needs_redraw;

    return SDL_APP_CONTINUE;
}

SDL_AppResult SDL_AppIterate(void *appstate)
{
    static int last_w = display::start_width;
    static int last_h = display::start_height;

    bool *needs_redraw = static_cast<bool*>(appstate);

    int w, h;
    SDL_GetWindowSize(display::window->sdl, &w, &h);
    if (w != last_w || h != last_h) {
        *needs_redraw = true;
        last_w = w;
        last_h = h;
    }

    if (*needs_redraw) {
        display::update(buffer);
        *needs_redraw = false;
    }

    display::present(strlen(buffer));
    return SDL_APP_CONTINUE;
}

SDL_AppResult SDL_AppEvent(void *appstate, SDL_Event *event)
{
    static bool ignore_input;
    Keycode code;

    bool *needs_redraw = static_cast<bool*>(appstate);
    switch (event->type) {
        case SDL_EVENT_WINDOW_SHOWN:
        case SDL_EVENT_WINDOW_EXPOSED:
        case SDL_EVENT_WINDOW_RESIZED:
        case SDL_EVENT_WINDOW_MOVED:
        case SDL_EVENT_WINDOW_RESTORED:

        // case SDL_EVENT_WINDOW_SHOWN:
        case SDL_EVENT_WINDOW_HIDDEN:
        // case SDL_EVENT_WINDOW_EXPOSED:
        // case SDL_EVENT_WINDOW_MOVED:
        // case SDL_EVENT_WINDOW_RESIZED:
        case SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED:
        case SDL_EVENT_WINDOW_METAL_VIEW_RESIZED:
        case SDL_EVENT_WINDOW_MINIMIZED:
        case SDL_EVENT_WINDOW_MAXIMIZED:
        // case SDL_EVENT_WINDOW_RESTORED:
        case SDL_EVENT_WINDOW_MOUSE_ENTER:
        case SDL_EVENT_WINDOW_MOUSE_LEAVE:
        case SDL_EVENT_WINDOW_FOCUS_GAINED:
        case SDL_EVENT_WINDOW_FOCUS_LOST:
        case SDL_EVENT_WINDOW_CLOSE_REQUESTED:
        case SDL_EVENT_WINDOW_HIT_TEST:
        case SDL_EVENT_WINDOW_ICCPROF_CHANGED:
        case SDL_EVENT_WINDOW_DISPLAY_CHANGED:
        case SDL_EVENT_WINDOW_DISPLAY_SCALE_CHANGED:
        case SDL_EVENT_WINDOW_SAFE_AREA_CHANGED:
        case SDL_EVENT_WINDOW_OCCLUDED:
        case SDL_EVENT_WINDOW_ENTER_FULLSCREEN:
        case SDL_EVENT_WINDOW_LEAVE_FULLSCREEN:
        case SDL_EVENT_WINDOW_DESTROYED:
        case SDL_EVENT_WINDOW_HDR_STATE_CHANGED:
            *needs_redraw = true;
            break;

        case SDL_EVENT_QUIT:
            return SDL_APP_SUCCESS;

        case SDL_EVENT_KEY_DOWN: {
            ignore_input = false;
            *needs_redraw = true;
            SDL_KeyboardEvent *ke = &event->key;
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
            strcpy(&buffer[buffer_idx], event->text.text);
            buffer_idx += strlen(event->text.text);
            *needs_redraw = true;
        } break;
    }

    return SDL_APP_CONTINUE;
}

void SDL_AppQuit(void *appstate, SDL_AppResult result)
{
    unused appstate;
    unused result;
    display::quit();
}

// int main()
// {
//
//     while (!quit) {
//         SDL_Event event = {};
//
//         bool ignore_input = false;
//         Keycode code;
//
//         if (SDL_WaitEventTimeout(&event, 16)) {
//         } else {
//         }
//
//         if (needs_redraw) {
//             display::update(buffer);
//             needs_redraw = false;
//         }
//         display::present(strlen(buffer));
//     }
//
//     display::quit();
//     SDL_Quit();
// }
