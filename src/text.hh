#include <SDL3/SDL_pixels.h>
#include <SDL3/SDL_surface.h>
#include <SDL3/SDL_render.h>
#include <SDL3_ttf/SDL_ttf.h>

namespace text {
    void print_line(const char *text, int x, int y, SDL_Color color = {0, 0, 0, 255});
    TTF_Font *get_font();

    namespace cfg {
        void init(SDL_Renderer *renderer);
        void use_font(TTF_Font *font);
        void cleanup();
    }
}
