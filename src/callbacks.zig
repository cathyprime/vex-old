const std = @import("std");
const sdl = @import("sdl");
const Context = @import("context.zig").Context;
const log = std.log.scoped(.sdl);

inline fn writeSDLError() void {
    log.err("{s}", .{ sdl.GetError() });
}

inline fn check(ok: bool) error{Failed}!void {
    if (!ok) {
        writeSDLError();
        return error.Failed;
    }
}

pub fn init(ctx: *Context) !bool {
    log.info("init", .{});
    try check(sdl.Init(sdl.INIT_VIDEO));

    var window: ?*sdl.Window = null;
    var renderer: ?*sdl.Renderer = null;
    try check(sdl.CreateWindowAndRenderer(
        "vex", 1280, 720,
        sdl.WINDOW_RESIZABLE,
        &window, &renderer
    ));
    ctx.window = window.?;
    ctx.renderer = renderer.?;

    return true;
}

pub fn tick(ctx: *Context) !bool {
    try check(sdl.SetRenderDrawColor(ctx.renderer, 0, 0, 0, 255));
    try check(sdl.RenderClear(ctx.renderer));
    try check(sdl.RenderPresent(ctx.renderer));

    return true;
}

pub fn onEvent(ctx: *Context, event: *sdl.Event) !bool {
    _ = ctx;
    if (event.type == sdl.EVENT_QUIT)
        return false;
    return true;
}

pub fn deinit(ctx: *Context, result: sdl.AppResult) void {
    log.info("deinit", .{});
    _ = ctx;
    _ = result;
}
