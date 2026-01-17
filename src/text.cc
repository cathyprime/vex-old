#include "text.hh"
#include "display.hh"
#include "iosevka.h"
#include <SDL3/SDL.h>
#include <SDL3/SDL_render.h>
#include <cstring>

static TTF_Font *active_font = nullptr;
static SDL_Surface *glyph_atlas = nullptr;
static SDL_Rect glyph_rects[128] = {};
static int char_width = 0;
static int char_height = 0;

void text::cfg::init()
{
    SDL_IOStream *rw = SDL_IOFromConstMem(Iosevka_Regular_ttc, Iosevka_Regular_ttc_len);
    TTF_Font *font = TTF_OpenFontIO(rw, true, 18);
    if (font) {
        text::cfg::use_font(font);
    }
}

void text::cfg::use_font(TTF_Font *font)
{
    if (!font) return;

    active_font = font;

    if (glyph_atlas) {
        SDL_DestroySurface(glyph_atlas);
        glyph_atlas = nullptr;
    }

    char_height = TTF_GetFontHeight(font);
    TTF_GetStringSize(font, "M", 0, &char_width, nullptr);

    const int glyph_count = 95;
    const int atlas_cols = 16;
    const int atlas_rows = (glyph_count + atlas_cols - 1) / atlas_cols;

    int atlas_width = char_width * atlas_cols;
    int atlas_height = char_height * atlas_rows;

    glyph_atlas = SDL_CreateSurface(atlas_width, atlas_height, SDL_PIXELFORMAT_RGBA32);
    if (!glyph_atlas) return;

    SDL_FillSurfaceRect(glyph_atlas, nullptr, SDL_MapSurfaceRGBA(glyph_atlas, 0, 0, 0, 0));

    SDL_Color white = {255, 255, 255, 255};
    for (int i = 0; i < glyph_count; i++) {
        char ch[2] = {static_cast<char>(32 + i), '\0'};
        SDL_Surface *glyph = TTF_RenderText_Blended(font, ch, 0, white);

        if (glyph) {
            int col = i % atlas_cols;
            int row = i / atlas_cols;
            SDL_Rect dest = {col * char_width, row * char_height, char_width, char_height};
            SDL_BlitSurface(glyph, nullptr, glyph_atlas, &dest);
            SDL_DestroySurface(glyph);

            glyph_rects[32 + i] = {
                col * char_width,
                row * char_height,
                char_width,
                char_height
            };
        }
    }
}

void text::cfg::cleanup()
{
    if (glyph_atlas) {
        SDL_DestroySurface(glyph_atlas);
        glyph_atlas = nullptr;
    }
    if (active_font) {
        TTF_CloseFont(active_font);
        active_font = nullptr;
    }
}

SDL_Surface *text::print_line(const char *text, SDL_Color color)
{
    if (!glyph_atlas || !text) return nullptr;

    int len = strlen(text);
    int width = len * char_width;
    int height = char_height;

    SDL_Surface *surface = SDL_CreateSurface(width, height, SDL_PIXELFORMAT_RGBA32);
    if (!surface) return nullptr;

    SDL_FillSurfaceRect(surface, nullptr, SDL_MapSurfaceRGBA(surface, 0, 0, 0, 0));

    int cur_x = 0;

    for (const char *p = text; *p; p++) {
        unsigned char ch = static_cast<unsigned char>(*p);

        if (ch < 32 || ch >= 127) {
            cur_x += char_width;
            continue;
        }

        SDL_Rect dest = {cur_x, 0, char_width, char_height};
        SDL_BlitSurface(glyph_atlas, &glyph_rects[ch], surface, &dest);

        cur_x += char_width;
    }

    if (color.r != 255 || color.g != 255 || color.b != 255) {
        SDL_SetSurfaceColorMod(surface, color.r, color.g, color.b);
    }
    if (color.a != 255) {
        SDL_SetSurfaceAlphaMod(surface, color.a);
    }

    return surface;
}

const TTF_Font* text::get_font()
{
    return active_font;
}
