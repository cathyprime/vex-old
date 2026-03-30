module main;

import core.runtime : Runtime;
import sdl;

struct App_State {
    SDL_Window*   window;
    SDL_Renderer* renderer;
}

void inspect_error(const Throwable* t) @nogc nothrow
{
    import core.stdc.stdio : fprintf, stderr;

    fprintf(stderr, "%.*s:%zu: %.*s: %.*s\n",
        cast(int) t.file.length,          t.file.ptr,
        t.line,
        cast(int) typeid(*t).name.length, typeid(*t).name.ptr,
        cast(int) t.msg.length,           t.msg.ptr);
}

extern(C) nothrow:

SDL_AppResult SDL_AppInit(void** appstate, int argc, char** argv)
{
    try {
        Runtime.initialize();
    } catch (Throwable t) {
        inspect_error(&t);
        return SDL_AppResult.SDL_APP_FAILURE;
    }

    auto state = new App_State;
    *appstate  = cast(void*) state;

    sdl_check(SDL_Init(SDL_INIT_VIDEO));
    sdl_check(SDL_CreateWindowAndRenderer(
        "vex", 1280, 720,
        SDL_WindowFlags.SDL_WINDOW_RESIZABLE,
        &state.window,
        &state.renderer
    ));

    return SDL_AppResult.SDL_APP_CONTINUE;
}

SDL_AppResult SDL_AppIterate(void* appstate)
{
    auto state = cast(App_State*) appstate;

    SDL_SetRenderDrawColor(state.renderer, 0, 0, 0, 255);
    SDL_RenderClear(state.renderer);
    SDL_RenderPresent(state.renderer);

    return SDL_AppResult.SDL_APP_CONTINUE;
}

SDL_AppResult SDL_AppEvent(void* appstate, SDL_Event* event)
{
    if (event.type == SDL_EVENT_QUIT)
        return SDL_AppResult.SDL_APP_SUCCESS;
    return SDL_AppResult.SDL_APP_CONTINUE;
}

void SDL_AppQuit(void* appstate, SDL_AppResult result)
{
    auto state = cast(App_State*) appstate;
    if (state) {
        SDL_DestroyRenderer(state.renderer);
        SDL_DestroyWindow(state.window);
    }
    try {
        Runtime.terminate();
    } catch (Throwable t) {
        inspect_error(&t);
    }
}
