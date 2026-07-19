const std = @import("std");
const sdl = @import("sdl");

pub const Context = struct {
    window: *sdl.Window = undefined,
    renderer: *sdl.Renderer = undefined,
};
