const std = @import("std");
const sdl = @import("sdl");

pub const Context = struct {
    // writer: *std.Io.Writer = undefined,
    window: *sdl.Window = undefined,
    renderer: *sdl.Renderer = undefined,
    count: u8 = 0,
};
