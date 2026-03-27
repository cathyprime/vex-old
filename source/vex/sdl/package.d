module vex.sdl;

alias SDL_Window    = void;
alias SDL_GLContext = void*;
alias SDL_Renderer  = void;

extern(C) @nogc nothrow {
    bool         SDL_Init(uint flags);
    void         SDL_Quit();
    SDL_Window*  SDL_CreateWindow(const char* title, int w, int h, ulong flags);
    void         SDL_DestroyWindow(SDL_Window* window);
    bool         SDL_PollEvent(SDL_Event* event);
    void         SDL_StartTextInput(SDL_Window* window);
    void         SDL_StopTextInput(SDL_Window* window);

    SDL_Renderer* SDL_CreateRenderer(SDL_Window* window, const char* name);
    void          SDL_DestroyRenderer(SDL_Renderer* renderer);
    bool          SDL_RenderPresent(SDL_Renderer* renderer);
    bool          SDL_SetRenderDrawColor(SDL_Renderer* renderer, ubyte r, ubyte g, ubyte b, ubyte a);
    bool          SDL_RenderClear(SDL_Renderer* renderer);
}

enum SDL_AppResult : int {
    SDL_APP_CONTINUE = 0,
    SDL_APP_SUCCESS  = 1,
    SDL_APP_FAILURE  = 2,
}

enum : uint {
    SDL_INIT_VIDEO = 0x00000020,
}

enum : ulong {
    SDL_WINDOW_OPENGL    = 0x0000000000000002,
    SDL_WINDOW_RESIZABLE = 0x0000000000000020,
}

enum : uint {
    SDL_EVENT_QUIT       = 0x100,
    SDL_EVENT_KEY_DOWN   = 0x300,
    SDL_EVENT_KEY_UP     = 0x301,
    SDL_EVENT_TEXT_INPUT = 0x303,
}

struct SDL_Keysym {
    int    scancode;
    int    sym;
    ushort mod;
}

struct SDL_KeyboardEvent {
    uint       type;
    ulong      timestamp;
    uint       windowID;
    uint       which;
    bool       down;
    bool       repeat;
    SDL_Keysym key;
}

struct SDL_TextInputEvent {
    uint     type;
    ulong    timestamp;
    uint     windowID;
    char[32] text;
}

union SDL_Event {
    uint               type;
    SDL_KeyboardEvent  key;
    SDL_TextInputEvent text;
    ubyte[128]         padding;
}
