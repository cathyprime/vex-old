#include "display.hh"

#include <SDL3/SDL_rect.h>
#include <SDL3/SDL_video.h>
#include <SDL3/SDL_render.h>
#include <SDL3_ttf/SDL_ttf.h>

#include <iosevka.h>

Window *display::window{};
Renderer *display::renderer{};
SDL_Texture *text_texture{};
SDL_Texture *statusline_texture{};
TTF_Font *font;

struct layout {
    SDL_Rect main_area   {};
    SDL_Rect status_line {};
    SDL_Rect echo_area   {};

    static layout calculate(int line_height, int w, int h)
    {
        return layout {
            .main_area = { 0, 0, w, h - 2 * line_height },
            .status_line = { 0, h - 2 * line_height, w, line_height },
            .echo_area = { 0, h - line_height, w, line_height }
        };
    }
};

static inline void render_statusline(const layout &layout_info)
{
    SDL_FRect statusline_rect;
    SDL_RectToFRect(&layout_info.status_line, &statusline_rect);
    SDL_SetRenderDrawColor(display::renderer->sdl, 0xf1, 0xd5, 0xd0, 255);
    SDL_RenderFillRect(display::renderer->sdl, &statusline_rect);

    if (statusline_texture) {
        SDL_FRect text_rect = {
            static_cast<float>(layout_info.status_line.x + 5),
            static_cast<float>(layout_info.status_line.y),
            0, 0
        };
        SDL_GetTextureSize(statusline_texture, &text_rect.w, &text_rect.h);
        SDL_RenderTexture(display::renderer->sdl, statusline_texture, NULL, &text_rect);
    }
}

static inline void render_echo_area(const layout &layout_info)
{
    SDL_FRect echo_rect;
    SDL_RectToFRect(&layout_info.echo_area, &echo_rect);
    SDL_SetRenderDrawColor(display::renderer->sdl, 0xff, 0xff, 0xff, 255);
    SDL_RenderFillRect(display::renderer->sdl, &echo_rect);
}

void display::init()
{
    TTF_Init();

    SDL_IOStream *font_stream = SDL_IOFromConstMem(Iosevka_Regular_ttc, Iosevka_Regular_ttc_len);
    font = TTF_OpenFontIO(font_stream, true, 18);

    static Window _window {
        "vex",
        display::start_width,
        display::start_height,
        SDL_WINDOW_RESIZABLE
    };

    static Renderer _renderer{_window};
    SDL_StartTextInput(_window);

    display::window = &_window;
    display::renderer = &_renderer;

    SDL_Color status_color = {0, 0, 0, 255};
    SDL_Surface *status_surface = TTF_RenderText_Blended(font, "vex :: *scratch*", 0, status_color);
    if (status_surface) {
        statusline_texture = SDL_CreateTextureFromSurface(display::renderer->sdl, status_surface);
        SDL_DestroySurface(status_surface);
    }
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
    int w, h;
    SDL_GetWindowSize(display::window->sdl, &w, &h);

    int line_height = TTF_GetFontHeight(font);
    layout layout_info = layout::calculate(line_height, w, h);

    SDL_SetRenderDrawColor(display::renderer->sdl, 0xff, 0xff, 0xff, 255);
    SDL_RenderClear(display::renderer->sdl);

    SDL_FRect dstrect = { 10, 0, 0, 0 };
    SDL_FRect cursor  = { 10 + static_cast<float>(10 * len), 0, 10, 25 };

    if (text_texture) {
        SDL_GetTextureSize(text_texture, &dstrect.w, &dstrect.h);
        cursor.x = 10 + dstrect.w;
        SDL_RenderTexture(display::renderer->sdl, text_texture, NULL, &dstrect);
    }

    SDL_SetRenderDrawColor(display::renderer->sdl, 0, 0, 0, 255);
    SDL_RenderFillRect(display::renderer->sdl, &cursor);

    render_statusline(layout_info);
    render_echo_area(layout_info);

    SDL_RenderPresent(display::renderer->sdl);
}

void display::quit()
{
    if (statusline_texture) {
        SDL_DestroyTexture(statusline_texture);
        statusline_texture = nullptr;
    }
    TTF_CloseFont(font);
    TTF_Quit();
}
