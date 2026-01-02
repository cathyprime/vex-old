#pragma once

#include <SDL3/SDL_video.h>
#include <SDL3/SDL_render.h>

struct Window {
    SDL_Window *window{};

    Window (const char *title, int w, int h, SDL_WindowFlags flags) {
        window = SDL_CreateWindow(title, w, h, flags);
        if (!window) {
            fprintf(stderr, "SDL_CreateWindow Error: %s\n", SDL_GetError());
            exit(1);
        }
    }

    operator SDL_Window *() {
        return window;
    }

    ~Window () {
        if (window) SDL_DestroyWindow(window);
    }
};

struct Renderer {
    SDL_Renderer *renderer{};

    Renderer(SDL_Window *window, const char *name = nullptr) {
        renderer = SDL_CreateRenderer(window, name);
        if (!renderer) {
            fprintf(stderr, "SDL_CreateRenderer Error: %s\n", SDL_GetError());
            exit(1);
        }
    }

    operator SDL_Renderer *() {
        return renderer;
    }

    ~Renderer() {
        if (renderer) SDL_DestroyRenderer(renderer);
    }
};
