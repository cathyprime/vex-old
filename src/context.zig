const std = @import("std");
const sdl = @import("sdl");

pub const Context = struct {
    allocator: std.mem.Allocator,
    window: ?*sdl.Window = null,
    renderer: ?*sdl.Renderer = null,
};
