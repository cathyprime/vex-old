#include <SDL3/SDL_pixels.h>
#include <SDL3/SDL_surface.h>
#include <SDL3_ttf/SDL_ttf.h>

namespace text {
    SDL_Surface *print_line(const char *text, SDL_Color color = {0, 0, 0, 255});
    const TTF_Font *get_font();

    namespace cfg {
        void init();
        void use_font(TTF_Font *font);
        void cleanup();
    }
}
