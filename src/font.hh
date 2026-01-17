#pragma once
#include <SDL3_ttf/SDL_ttf.h>
#include <SDL3/SDL_surface.h>

namespace font {
    struct Font_Atlas {
        static constexpr size_t glyph_count = 128;
        SDL_Texture *texture = nullptr;
        SDL_Rect glyphs[glyph_count];

        Font_Atlas() {
            memset(&glyphs, 0, sizeof(SDL_Rect) * glyph_count);
        }
        ~Font_Atlas() {
            if (texture) SDL_DestroyTexture(texture);
        }
        const SDL_Rect &operator[](int idx)
        {
            return glyphs[idx];
        }
    };

    struct Font {
        TTF_Font *sdl {};
        Font_Atlas atlas {};

        static Font open(const char *path, float font_size);
        static Font open(const void *mem, size_t size, float font_size);
        bool draw_text(char *text, SDL_Surface *destination, const SDL_Rect *area);
        ~Font();
    };
}
