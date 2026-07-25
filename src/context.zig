const std = @import("std");
const sdl = @import("sdl");
const ft = @import("freetype");

pub const Context = struct {
    allocator: std.mem.Allocator,

    // sdl
    window:   ?*sdl.Window   = null,
    renderer: ?*sdl.Renderer = null,

    // freetype
    freetype:   ft.Library   = null,
    font_face:  ft.Face      = null
};
