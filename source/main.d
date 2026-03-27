module main;

import core.runtime : Runtime;
import vex.sdl;

struct AppState {
    SDL_Window*   window;
    SDL_Renderer* renderer;
}

extern(C):

SDL_AppResult SDL_AppInit(void** appstate, int argc, char** argv) nothrow {
    Runtime.initialize();

    auto state    = new AppState;
    *appstate     = cast(void*) state;

    SDL_Init(SDL_INIT_VIDEO);
    state.window   = SDL_CreateWindow("vex", 1280, 720, SDL_WINDOW_RESIZABLE);
    state.renderer = SDL_CreateRenderer(state.window, null);

    return SDL_AppResult.SDL_APP_CONTINUE;
}

SDL_AppResult SDL_AppIterate(void* appstate) nothrow {
    auto state = cast(AppState*) appstate;

    SDL_SetRenderDrawColor(state.renderer, 0, 0, 0, 255);
    SDL_RenderClear(state.renderer);
    SDL_RenderPresent(state.renderer);

    return SDL_AppResult.SDL_APP_CONTINUE;
}

SDL_AppResult SDL_AppEvent(void* appstate, SDL_Event* event) nothrow {
    if (event.type == SDL_EVENT_QUIT)
        return SDL_AppResult.SDL_APP_SUCCESS;
    return SDL_AppResult.SDL_APP_CONTINUE;
}

void SDL_AppQuit(void* appstate, SDL_AppResult result) nothrow {
    auto state = cast(AppState*) appstate;
    if (state) {
        SDL_DestroyRenderer(state.renderer);
        SDL_DestroyWindow(state.window);
    }
    SDL_Quit();
    Runtime.terminate();
}
