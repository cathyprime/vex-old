#include "display.hh"

#include <SDL3/SDL_video.h>
#include <SDL3/SDL_render.h>
#include <SDL3_ttf/SDL_ttf.h>

#include <iosevka.h>

constexpr int start_height = 600;
constexpr int start_width = 800;

Window *display::window{};
Renderer *display::renderer{};
SDL_Texture *text_texture{};
TTF_Font *font;

void display::init()
{
    TTF_Init();

    SDL_IOStream *font_stream = SDL_IOFromConstMem(Iosevka_Regular_ttc, Iosevka_Regular_ttc_len);
    font = TTF_OpenFontIO(font_stream, true, 24);

    static Window _window {
        "vex",
        start_width,
        start_height,
        SDL_WINDOW_RESIZABLE
    };

    static Renderer _renderer{_window};
    SDL_StartTextInput(_window);

    display::window = &_window;
    display::renderer = &_renderer;
}

void display::update(char *buffer)
{
    SDL_Color color = {0, 0, 0, 255};
    SDL_Surface *text_surface = TTF_RenderText_Blended(font, buffer, 0, color);
    if (text_texture) {
        SDL_DestroyTexture(text_texture);
        text_texture = nullptr;
    }
    if (text_surface) {
        text_texture = SDL_CreateTextureFromSurface(display::renderer->sdl, text_surface);
        SDL_DestroySurface(text_surface);
    }
}

void display::present(size_t len)
{
    SDL_SetRenderDrawColor(display::renderer->sdl, 0xff, 0xff, 0xff, 255);
    SDL_RenderClear(display::renderer->sdl);

    SDL_FRect dstrect = { 10, 0, static_cast<float>(10 * len), 25 };
    SDL_FRect cursor  = { 10 + static_cast<float>(10 * len), 0, 10, 25 };

    if (text_texture)
        SDL_RenderTexture(display::renderer->sdl, text_texture, NULL, &dstrect);

    SDL_SetRenderDrawColor(display::renderer->sdl, 0, 0, 0, 255);
    SDL_RenderFillRect(display::renderer->sdl, &cursor);
    SDL_RenderPresent(display::renderer->sdl);
}

void display::quit()
{
    TTF_CloseFont(font);
    TTF_Quit();
}
