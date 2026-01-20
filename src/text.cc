#include "text.hh"
#include "display.hh"
#include "iosevka.h"
#include <SDL3/SDL.h>
#include <SDL3/SDL_render.h>
#include <cstring>
#include <cstdlib>

constexpr usize texture_size = 512;
constexpr usize glyph_count = 128;
static SDL_Renderer *renderer = nullptr;
static TTF_Font *active_font = nullptr;
static SDL_Surface *glyph_atlas = nullptr;
static SDL_Rect glyphs[glyph_count] {};
static s32 char_width = 0;
static s32 char_height = 0;

SDL_Color default_color = {255, 255, 255, 255};

char32 unicode::next_glyph(const char* str, usize& pos)
{
    const u8* s = (const u8*)(str + pos);
    char32 codepoint;

    if ((*s & 0x80) == 0) {
        codepoint = *s;
        pos += 1;
    } else if ((*s & 0xE0) == 0xC0) {
        // 2-byte: 110xxxxx 10xxxxxx
        codepoint = ((s[0] & 0x1F) << 6);
        codepoint |= (s[1] & 0x3F);
        pos += 2;
    } else if ((*s & 0xF0) == 0xE0) {
        // 3-byte: 1110xxxx 10xxxxxx 10xxxxxx
        codepoint = ((s[0] & 0x0F) << 12);
        codepoint |= ((s[1] & 0x3F) << 6);
        codepoint |= (s[2] & 0x3F);
        pos += 3;
    } else if ((*s & 0xF8) == 0xF0) {
        // 4-byte: 11110xxx 10xxxxxx 10xxxxxx 10xxxxxx
        codepoint = ((s[0] & 0x07) << 18);
        codepoint |= ((s[1] & 0x3F) << 12);
        codepoint |= ((s[2] & 0x3F) << 6);
        codepoint |= (s[3] & 0x3F);
        pos += 4;
    } else {
        // Invalid, skip byte
        codepoint = unicode::INVALID_CODE;
        pos += 1;
    }

    return codepoint;
}

static bool is_cached(u32 codepoint)
{
    return codepoint >= 32 && codepoint < glyph_count - 1;
}

void text::cfg::init(SDL_Renderer *r)
{
    renderer = r;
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

    TTF_GetStringSize(font, "M", 1, &char_width, &char_height);

    memset(&glyphs, 0, sizeof(SDL_Rect) * glyph_count);

    glyph_atlas = SDL_CreateSurface(texture_size, texture_size, SDL_PIXELFORMAT_RGBA32);
    if (!glyph_atlas) return;

    SDL_FillSurfaceRect(glyph_atlas, nullptr, SDL_MapSurfaceRGBA(glyph_atlas, 0, 0, 0, 0));

    SDL_Rect dest;
    for (s32 i = ' '; i <= 'z'; ++i) {
        SDL_Surface *glyph = TTF_RenderText_Blended(font, (char*)&i, 1, default_color);

        TTF_GetStringSize(font, (char*)&i, 1, &dest.w, &dest.h);

        if (dest.x + dest.w >= static_cast<s32>(texture_size)) {
            dest.x = 0;
            dest.y += dest.h + 1;
            if (dest.y + dest.h >= static_cast<s32>(texture_size)) {
                SDL_LogMessage(SDL_LOG_CATEGORY_APPLICATION, SDL_LOG_PRIORITY_CRITICAL, "Out of glyph space in %zux%zu font atlas texture map.", texture_size, texture_size);
                exit(1);
            }
        }

        SDL_BlitSurface(glyph, nullptr, glyph_atlas, &dest);

        glyphs[i] = dest;
        dest.x += dest.w;
        SDL_DestroySurface(glyph);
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
    renderer = nullptr;
}

void text::print_line(const char *text, s32 x, s32 y, SDL_Color color)
{
    if (!glyph_atlas || !text) return;

    SDL_Surface *line_surface = SDL_CreateSurface(strlen(text) * char_width, char_height, SDL_PIXELFORMAT_RGBA32);
    if (!line_surface) return;

    s32 cur_x = 0;

    for (const char *p = text; *p; p++) {
        unsigned char ch = static_cast<unsigned char>(*p);

        const SDL_Rect *glyph;

        if (!is_cached(ch)) {
            SDL_Surface *glyph_surface = TTF_RenderText_Blended(active_font, p, 1, default_color);
            if (glyph_surface) {
                SDL_Rect dest = {cur_x, 0, glyph_surface->w, glyph_surface->h};
                SDL_BlitSurface(glyph_surface, nullptr, line_surface, &dest);
                cur_x += glyph_surface->w;
                SDL_DestroySurface(glyph_surface);
            }
        } else {
            glyph = &glyphs[(s32)*p];

            SDL_Rect dest = {cur_x, 0, glyph->w, glyph->h};
            SDL_BlitSurface(glyph_atlas, &glyphs[ch], line_surface, &dest);

            cur_x += char_width;
        }
    }

    SDL_SetSurfaceColorMod(line_surface, color.r, color.g, color.b);
    SDL_SetSurfaceAlphaMod(line_surface, color.a);

    SDL_Texture *texture = SDL_CreateTextureFromSurface(renderer, line_surface);
    SDL_DestroySurface(line_surface);

    if (texture) {
        SDL_FRect dest_rect = {static_cast<float>(x), static_cast<float>(y), static_cast<float>(cur_x), static_cast<float>(char_height)};
        SDL_RenderTexture(renderer, texture, nullptr, &dest_rect);
        SDL_DestroyTexture(texture);
    }
}

TTF_Font *text::get_font()
{
    return active_font;
}
