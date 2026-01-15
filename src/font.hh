#pragma once
#include <SDL3_ttf/SDL_ttf.h>
#include <SDL3/SDL_surface.h>

namespace font {
    struct Font_Atlas;
    struct Font {
        TTF_Font *sdl;
        Font_Atlas *atlas;

        static Font open(const char *path);
        bool draw_text(char *text, SDL_Surface *destination, const SDL_Rect *area);
        ~Font();
    };
}
