#include "input.hh"
#include <SDL3/SDL_log.h>
#include <SDL3/SDL_keycode.h>
#include <assert.h>

bool needs_textinput(SDL_KeyboardEvent *ke)
{
    return ke->mod & SDL_KMOD_MODE;
}

void print(Keycode &kc)
{
    char buffer[20];
    size_t idx = 0;

    if (kc.mod & SDL_KMOD_CTRL) {
        buffer[idx++] = 'C';
        buffer[idx++] = '-';
    }

    if (kc.mod & SDL_KMOD_ALT) {
        buffer[idx++] = 'M';
        buffer[idx++] = '-';
    }

    if (kc.mod & SDL_KMOD_GUI) {
        buffer[idx++] = 'S';
        buffer[idx++] = '-';
    }

    if (kc.mod & SDL_KMOD_SHIFT) {
        buffer[idx++] = 's';
        buffer[idx++] = '-';
    }

    if (kc.ch.is_keycode) {
        bool ok = SDLK_LCTRL > kc.ch.as_keycode && kc.ch.as_keycode < SDLK_RGUI;
        if (!ok) return;
    }

    strcpy(&buffer[idx], kc.ch.as_string);
    idx += strlen(kc.ch.as_string);
    buffer[idx] = '\0';

    SDL_Log("%s", buffer);
}

void print(SDL_KeyboardEvent *ke)
{
    char buffer[15];
    size_t idx = 0;

    if (ke->mod & SDL_KMOD_CTRL) {
        buffer[idx++] = 'C';
        buffer[idx++] = '-';
    }

    if (ke->mod & SDL_KMOD_ALT) {
        buffer[idx++] = 'M';
        buffer[idx++] = '-';
    }

    if (ke->mod & SDL_KMOD_GUI) {
        buffer[idx++] = 'S';
        buffer[idx++] = '-';
    }

    if (ke->mod & SDL_KMOD_SHIFT) {
        buffer[idx++] = 's';
        buffer[idx++] = '-';
    }

    if (ke->mod & SDL_KMOD_MODE) {
        buffer[idx++] = 'G';
        buffer[idx++] = '-';
    }

    bool ok = SDLK_LCTRL > ke->key && ke->key < SDLK_RGUI;
    if (!ok) return;

    buffer[idx++] = ke->key;
    buffer[idx] = '\0';

    SDL_Log("%s", buffer);
}
