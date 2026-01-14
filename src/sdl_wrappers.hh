#pragma once

#include <SDL3/SDL_log.h>
#include <SDL3/SDL_video.h>
#include <SDL3/SDL_render.h>

struct Window {
    SDL_Window *sdl{};

    Window (const char *title, int w, int h, SDL_WindowFlags flags) {
        sdl = SDL_CreateWindow(title, w, h, flags);
        if (!sdl) {
            SDL_LogError(1, "SDL_CreateWindow Error: %s\n", SDL_GetError());
        }
    }

    operator SDL_Window *() {
        return sdl;
    }

    ~Window () {
        if (sdl) SDL_DestroyWindow(sdl);
    }
};

struct Renderer {
    SDL_Renderer *sdl{};

#ifdef _WIN32
#define default_name "opengles2"
#else
#define default_name nullptr
#endif
    Renderer(SDL_Window *window, const char *name = default_name) {
        sdl = SDL_CreateRenderer(window, name);
        if (!sdl) {
            SDL_LogError(1, "SDL_CreateRenderer Error: %s\n", SDL_GetError());
        }
    }
#undef default_name

    operator SDL_Renderer *() {
        return sdl;
    }

    ~Renderer() {
        if (sdl) SDL_DestroyRenderer(sdl);
    }
};
