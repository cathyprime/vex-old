#include "font.hh"
#include "display.hh"

#include <cat_arena.hh>
#include <cstdlib>

constexpr size_t texture_size = 512;

// template<typename T = void>
font::Font open_common(TTF_Font *font)
{
    SDL_Surface *surface = SDL_CreateSurface(texture_size, texture_size, SDL_PIXELFORMAT_RGBA32);

    SDL_SetSurfaceColorKey(surface, true, SDL_MapRGBA(
        SDL_GetPixelFormatDetails(surface->format),
        nullptr, 0, 0, 0, 0
    ));

    font::Font result;
    result.sdl = font;

    SDL_Rect dest;
    dest.x = 0;
    dest.y = 0;

    for (char i = ' '; i <= 'z'; ++i) {
        SDL_Surface *text = TTF_RenderText_Blended(font, &i, 1, {255, 255, 255, 255});
        TTF_GetStringSize(font, &i, 1, &dest.w, &dest.h);

        if (dest.x + dest.w >= static_cast<int>(texture_size)) {
            dest.x = 0;
            dest.y += dest.h + 1;
            if (dest.y + dest.h >= static_cast<int>(texture_size)) {
                SDL_LogMessage(SDL_LOG_CATEGORY_APPLICATION, SDL_LOG_PRIORITY_CRITICAL, "Out of glyph space in %zux%zu font atlas texture map.", texture_size, texture_size);
                exit(1);
            }
        }

        result.atlas.glyphs[static_cast<int>(i)] = dest;
        dest.x += dest.w;
        SDL_DestroySurface(text);
    }

    result.atlas.texture = SDL_CreateTextureFromSurface(display::renderer->sdl, surface);
    SDL_DestroySurface(surface);

    return result;
}

font::Font font::Font::open(const void *mem, size_t size, float font_size)
{
    SDL_IOStream *font_stream = SDL_IOFromConstMem(mem, size);
    return open_common(TTF_OpenFontIO(font_stream, true, font_size));
}

font::Font font::Font::open(const char *path, float font_size)
{
    return open_common(TTF_OpenFont(path, font_size));
}

font::Font::~Font()
{
    if (sdl) TTF_CloseFont(sdl);
}
