const std = @import("std");
const sdl = @import("sdl");
const Io = std.Io;
const Context = @import("context.zig").Context;

var g_ctx: Context = .{};

pub fn main(init: std.process.Init) !u8 {
    var w: std.Io.File.Writer = .init(.stdout(), init.io, &.{});
    g_ctx.writer = &w.interface;
    try g_ctx.writer.writeAll("Hi!!!\n");
    return @intCast(sdl.RunApp(0, null, SDL_callback, null));
}

fn SDL_callback(argc: c_int, argv: [*c][*c]u8) callconv(.c) c_int {
    return sdl.EnterAppMainCallbacks(
        argc, argv,
        SDL_AppInit, SDL_AppIterate, SDL_AppEvent, SDL_AppQuit
    );
}

inline fn ctx_from(appstate: ?*anyopaque) *Context {
    return @ptrCast(@alignCast(appstate.?));
}

export fn SDL_AppInit(appstate: ?*?*anyopaque, argc: c_int, argv: ?[*]?[*]u8) callconv(.c) sdl.AppResult {
    _ = argc;
    _ = argv;

    appstate.?.* = &g_ctx;

    return sdl.APP_CONTINUE;
}

export fn SDL_AppIterate(appstate: ?*anyopaque) callconv(.c) sdl.AppResult {
    const ctx = ctx_from(appstate);
    // ctx.writer.print("ctx.count = {d}\n", .{ ctx.count }) catch {};
    if (ctx.count < 5) {
        ctx.writer.writeAll("HAIA from SDL_AppIterate\n") catch return sdl.APP_FAILURE;
        ctx.count += 1;
    } else return sdl.APP_SUCCESS;
    return sdl.APP_CONTINUE;
}

export fn SDL_AppEvent(appstate: ?*anyopaque, event: ?*sdl.Event) callconv(.c) sdl.AppResult {
    const ctx = ctx_from(appstate);
    _ = ctx;
    if (event) |e| {
        if (e.type == sdl.EVENT_QUIT) return sdl.APP_SUCCESS;
    }
    return sdl.APP_CONTINUE;
}

export fn SDL_AppQuit(appstate: ?*anyopaque, result: sdl.AppResult) callconv(.c) void {
    _ = appstate;
    _ = result;
}
