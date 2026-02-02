module;
#include <prelude.hh>
export module vex.input;

import vex.types;

export struct Keycode {
    SDL_Keycode key{};
    SDL_Keymod mod{};

    void print() const;
};

export bool is_command(Keycode &kc);

void Keycode::print() const
{
    char buf[20];
    s32 pos = 0;

    if (mod & SDL_KMOD_CTRL)  pos += snprintf(buf + pos, sizeof(buf) - pos, "C-");
    if (mod & SDL_KMOD_ALT)   pos += snprintf(buf + pos, sizeof(buf) - pos, "M-");
    if (mod & SDL_KMOD_SHIFT) pos += snprintf(buf + pos, sizeof(buf) - pos, "S-");

    if (key >= SDLK_A && key <= SDLK_Z) {
        pos += snprintf(buf + pos, sizeof(buf) - pos, "%c", static_cast<char>(key));
    } else if (key >= SDLK_0 && key <= SDLK_9) {
        pos += snprintf(buf + pos, sizeof(buf) - pos, "%c", static_cast<char>(key));
    } else {
        switch (key) {
            case SDLK_RETURN:      pos += snprintf(buf + pos, sizeof(buf) - pos, "RET"); break;
            case SDLK_ESCAPE:      pos += snprintf(buf + pos, sizeof(buf) - pos, "ESC"); break;
            case SDLK_BACKSPACE:   pos += snprintf(buf + pos, sizeof(buf) - pos, "BS"); break;
            case SDLK_TAB:         pos += snprintf(buf + pos, sizeof(buf) - pos, "TAB"); break;
            case SDLK_SPACE:       pos += snprintf(buf + pos, sizeof(buf) - pos, "SPC"); break;
            case SDLK_UP:          pos += snprintf(buf + pos, sizeof(buf) - pos, "UP"); break;
            case SDLK_DOWN:        pos += snprintf(buf + pos, sizeof(buf) - pos, "DOWN"); break;
            case SDLK_LEFT:        pos += snprintf(buf + pos, sizeof(buf) - pos, "LEFT"); break;
            case SDLK_RIGHT:       pos += snprintf(buf + pos, sizeof(buf) - pos, "RIGHT"); break;
            default:               pos += snprintf(buf + pos, sizeof(buf) - pos, "UNK"); break;
        }
    }

    SDL_Log("%s", buf);
}

bool is_command(Keycode &kc)
{
    if (kc.mod & SDL_KMOD_CTRL) return true;
    if (kc.mod & SDL_KMOD_ALT)  return true;

    switch (kc.key) {
        case SDLK_RETURN:
        case SDLK_ESCAPE:
        case SDLK_BACKSPACE:
        case SDLK_UP:
        case SDLK_DOWN:
        case SDLK_LEFT:
        case SDLK_RIGHT: return true;
    }

    return false;
}
