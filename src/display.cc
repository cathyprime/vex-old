module;
#include <prelude.hh>
export module vex.display;

import vex.types;
import vex.sdl_wrappers;
import vex.text;

static char *current_buffer;

struct Layout {
    SDL_Rect main_area   {};
    SDL_Rect status_line {};
    SDL_Rect echo_area   {};

    static Layout calculate(s32 line_height, s32 w, s32 h)
    {
        return Layout {
            .main_area = { 0, 0, w, h - 2 * line_height },
            .status_line = { 0, h - 2 * line_height, w, line_height },
            .echo_area = { 0, h - line_height, w, line_height }
        };
    }
};

static inline void render_statusline(const Layout &layout_info, Renderer *renderer)
{
    SDL_FRect statusline_rect;
    SDL_RectToFRect(&layout_info.status_line, &statusline_rect);
    SDL_SetRenderDrawColor(renderer->sdl, 0xf1, 0xd5, 0xd0, 255);
    SDL_RenderFillRect(renderer->sdl, &statusline_rect);
}

static inline void render_echo_area(const Layout &layout_info, Renderer *renderer)
{
    SDL_FRect echo_rect;
    SDL_RectToFRect(&layout_info.echo_area, &echo_rect);
    SDL_SetRenderDrawColor(renderer->sdl, 0xff, 0xff, 0xff, 255);
    SDL_RenderFillRect(renderer->sdl, &echo_rect);
}

export namespace display {
    extern Window *window;
    extern Renderer *renderer;

    constexpr s32 start_width = 800;
    constexpr s32 start_height = 600;

    void init();
    void update(char *buffer);
    void present();
    void quit();
}

Window *display::window{};
Renderer *display::renderer{};

void display::init()
{
    TTF_Init();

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

    text::cfg::init(display::renderer->sdl);
}

void display::update(char *buffer)
{
    current_buffer = buffer;
}

void display::present()
{
    s32 w, h;
    SDL_GetWindowSize(display::window->sdl, &w, &h);

    s32 line_height = TTF_GetFontHeight(text::get_font());
    Layout layout_info = Layout::calculate(line_height, w, h);

    SDL_SetRenderDrawColor(display::renderer->sdl, 0xff, 0xff, 0xff, 255);
    SDL_RenderClear(display::renderer->sdl);

    if (current_buffer) {
        text::print_line(current_buffer, 10, 0);

        s32 width;
        TTF_GetStringSize(text::get_font(), current_buffer, 0, &width, nullptr);

        SDL_FRect cursor = { 10 + static_cast<float>(width), 0, 10, 25 };
        SDL_SetRenderDrawColor(display::renderer->sdl, 0, 0, 0, 255);
        SDL_RenderFillRect(display::renderer->sdl, &cursor);
    }

    render_statusline(layout_info, display::renderer);
    render_echo_area(layout_info, display::renderer);

    text::print_line("vex :: *scratch*", layout_info.status_line.x + 5, layout_info.status_line.y);

    SDL_RenderPresent(display::renderer->sdl);
}

void display::quit()
{
    text::cfg::cleanup();
    TTF_Quit();
}
