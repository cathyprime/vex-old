module sdl;

T sdl_check(T)(T val) nothrow @nogc
 {
     import std.traits : isPointer;
     static if (isPointer!T)
         immutable ok = val !is null;
     else
         immutable ok = cast(bool) val;
     if (!ok) {
         SDL_Log("SDL error: %s", SDL_GetError());
         assert(0);
     }
     return val;
}

extern(C) @nogc nothrow:

alias SDL_Window    = void;
alias SDL_GLContext = void*;
alias SDL_Renderer  = void;

enum SDL_AppResult : int {
    Continue = 0,
    Success  = 1,
    Failure  = 2,
}

enum : uint {
    SDL_INIT_VIDEO = 0x00000020,
}

enum SDL_WindowFlags : ulong {
    Fullscreen        = 0x0000000000000001,    /**< window is in fullscreen mode */
    Opengl            = 0x0000000000000002,    /**< window usable with OpenGL context */
    Occluded          = 0x0000000000000004,    /**< window is occluded */
    Hidden            = 0x0000000000000008,    /**< window is neither mapped onto the desktop nor shown in the taskbar/dock/window list; SDL_ShowWindow() is required for it to become visible */
    Borderless        = 0x0000000000000010,    /**< no window decoration */
    Resizable         = 0x0000000000000020,    /**< window can be resized */
    Minimized         = 0x0000000000000040,    /**< window is minimized */
    Maximized         = 0x0000000000000080,    /**< window is maximized */
    MouseGrabbed      = 0x0000000000000100,    /**< window has grabbed mouse input */
    InputFocus        = 0x0000000000000200,    /**< window has input focus */
    MouseFocus        = 0x0000000000000400,    /**< window has mouse focus */
    External          = 0x0000000000000800,    /**< window not created by SDL */
    Modal             = 0x0000000000001000,    /**< window is modal */
    HighPixelDensity  = 0x0000000000002000,    /**< window uses high pixel density back buffer if possible */
    MouseCapture      = 0x0000000000004000,    /**< window has mouse captured (unrelated to MOUSE_GRABBED) */
    MouseRelativeMode = 0x0000000000008000,    /**< window has relative mode enabled */
    AlwaysOnTop       = 0x0000000000010000,    /**< window should always be above others */
    Utility           = 0x0000000000020000,    /**< window should be treated as a utility window, not showing in the task bar and window list */
    Tooltip           = 0x0000000000040000,    /**< window should be treated as a tooltip and does not get mouse or keyboard focus, requires a parent window */
    PopupMenu         = 0x0000000000080000,    /**< window should be treated as a popup menu, requires a parent window */
    KeyboardGrabbed   = 0x0000000000100000,    /**< window has grabbed keyboard input */
    FillDocument      = 0x0000000000200000,    /**< window is in fill-document mode (Emscripten only), since SDL 3.4.0 */
    Vulkan            = 0x0000000010000000,    /**< window usable for Vulkan surface */
    Metal             = 0x0000000020000000,    /**< window usable for Metal view */
    Transparent       = 0x0000000040000000,    /**< window with transparent buffer */
    NotFocusable      = 0x0000000080000000    /**< window should not be focusable */
}

enum SDL_Event_Type: uint {
    Quit       = 0x100,
    KeyDown   = 0x300,
    KeyUp     = 0x301,
    TextInput = 0x303,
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

bool SDL_Init(uint flags);
void SDL_Quit();
SDL_Window* SDL_CreateWindow(const char* title, int w, int h, SDL_WindowFlags flags);
void SDL_DestroyWindow(SDL_Window* window);
bool SDL_PollEvent(SDL_Event* event);
void SDL_StartTextInput(SDL_Window* window);
void SDL_StopTextInput(SDL_Window* window);

SDL_Renderer* SDL_CreateRenderer(SDL_Window* window, const char* name);
void SDL_DestroyRenderer(SDL_Renderer* renderer);
bool SDL_RenderPresent(SDL_Renderer* renderer);
bool SDL_SetRenderDrawColor(SDL_Renderer* renderer, ubyte r, ubyte g, ubyte b, ubyte a);
bool SDL_RenderClear(SDL_Renderer* renderer);
bool SDL_CreateWindowAndRenderer(const char* title, int width, int height, SDL_WindowFlags window_flags, SDL_Window** window, SDL_Renderer** renderer);
const(char)* SDL_GetError();
void SDL_Log(const(char)* fmt, ...);
