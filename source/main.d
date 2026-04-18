module main;

import core.runtime : Runtime;
import sdl;

import vex.state;

void inspect_error(const Throwable* t) @nogc nothrow
{
    import core.stdc.stdio : fprintf, stderr;

    fprintf(stderr, "%.*s:%zu: %.*s: %.*s\n",
            cast(int) t.file.length,          t.file.ptr,
            t.line,
            cast(int) typeid(*t).name.length, typeid(*t).name.ptr,
            cast(int) t.msg.length,           t.msg.ptr);
}

extern(C) nothrow @trusted:

SDL_AppResult SDL_AppInit(void** appstate, int argc, char** argv)
{
    import core.stdc.stdlib : malloc;
    import core.lifetime    : emplace;

    try {
        Runtime.initialize();
    } catch (Throwable t) {
        inspect_error(&t);
        return SDL_AppResult.Failure;
    }

    auto mem = malloc(Vex_State.sizeof)[0 .. Vex_State.sizeof];
    *appstate = emplace!Vex_State(mem);

    sdl_check(SDL_Init(SDL_INIT_VIDEO));
    sdl_check(SDL_CreateWindowAndRenderer(
        "vex", 1280, 720,
        SDL_WindowFlags.Resizable,
        &(cast(Vex_State*) *appstate).window,
        &(cast(Vex_State*) *appstate).renderer
    ));

    return SDL_AppResult.Continue;
}

SDL_AppResult SDL_AppIterate(void* appstate)
{
    auto state = cast(Vex_State*) appstate;

    SDL_SetRenderDrawColor(state.renderer, 0, 0, 0, 255);
    SDL_RenderClear(state.renderer);
    SDL_RenderPresent(state.renderer);

    return SDL_AppResult.Continue;
}

SDL_AppResult SDL_AppEvent(void* appstate, SDL_Event* event)
{
    if (event.type == SDL_Event_Type.Quit)
        return SDL_AppResult.Success;
    return SDL_AppResult.Continue;
}

void SDL_AppQuit(void* appstate, SDL_AppResult result)
{
    import core.stdc.stdlib : free;
    auto state = cast(Vex_State*) appstate;
    if (state) {
        SDL_DestroyRenderer(state.renderer);
        SDL_DestroyWindow(state.window);
    }
    free(appstate);
    try {
        Runtime.terminate();
    } catch (Throwable t) {
        inspect_error(&t);
    }
}
