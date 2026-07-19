const std = @import("std");
const sdl = @import("sdl");
const Context = @import("context.zig").Context;
const build_mode = @import("builtin").mode;
const log_utils = @import("log_utils.zig");

const Io = std.Io;
const sdl_log = std.log.scoped(.sdl);

var g_ctx: Context = .{};

pub const std_options: std.Options = .{
    .log_level = switch (build_mode) {
        .Debug => .debug,
        .ReleaseSafe, .ReleaseFast, .ReleaseSmall => .warn,
    },
    .log_scope_levels = &.{
        .{ .scope = .sdl, .level = .debug },
    },
    .logFn = log_utils.logger,
};

pub fn main(init: std.process.Init) u8 {
    var buffer: [1024]u8 = undefined;
    var w: std.Io.File.Writer = .init(.stdout(), init.io, &buffer);
    defer log_utils.flush();

    const mode = std.Io.Terminal.Mode.detect(
        init.io, .stdout(),
        if (init.environ_map.get("NO_COLOR")) |v| v.len > 0 else false,
        if (init.environ_map.get("CLICOLOR_FORCE")) |v| v.len > 0 else false,
    ) catch .no_color;

    log_utils.init(init.io, .{
        .writer = &w.interface,
        .mode = mode,
    });

    return @intCast(sdl.RunApp(0, null, SDL_callback, null));
}

fn SDL_callback(argc: c_int, argv: [*c][*c]u8) callconv(.c) c_int {
    return sdl.EnterAppMainCallbacks(
        argc, argv,
        start, tick, on_event, stop
    );
}

inline fn ctx_from(appstate: ?*anyopaque) *Context {
    return @ptrCast(@alignCast(appstate.?));
}

fn start(appstate: ?*?*anyopaque, argc: c_int, argv: ?[*]?[*]u8) callconv(.c) sdl.AppResult {
    _ = argc;
    _ = argv;
    sdl_log.debug("entering start()", .{});
    sdl_log.info("entering start()", .{});
    sdl_log.warn("entering start()", .{});
    sdl_log.err("entering start()", .{});

    appstate.?.* = &g_ctx;
    const ctx = ctx_from(appstate.?.*);

    if (!sdl.Init(sdl.INIT_VIDEO)) {
        sdl_log.err("sdl error: {s}", .{ sdl.GetError() });
        return sdl.APP_FAILURE;
    }

    var window: ?*sdl.Window = null;
    var renderer: ?*sdl.Renderer = null;
    if (!sdl.CreateWindowAndRenderer("vex", 1280, 720, sdl.WINDOW_RESIZABLE, &window, &renderer)) {
        sdl_log.err("sdl error: {s}", .{ sdl.GetError() });
        return sdl.APP_FAILURE;
    }
    ctx.window = window.?;
    ctx.renderer = renderer.?;

    return sdl.APP_CONTINUE;
}

fn tick(appstate: ?*anyopaque) callconv(.c) sdl.AppResult {
    sdl_log.debug("entering tick()", .{});
    const ctx = ctx_from(appstate);
    if (ctx.count < 5) {
        // ctx.writer.writeAll("HAIA from tick\n") catch return sdl.APP_FAILURE;
        ctx.count += 1;
    } else return sdl.APP_SUCCESS;
    return sdl.APP_CONTINUE;
}

fn on_event(appstate: ?*anyopaque, event: ?*sdl.Event) callconv(.c) sdl.AppResult {
    sdl_log.debug("entering on_event()", .{});
    const ctx = ctx_from(appstate);
    _ = ctx;
    if (event) |e| {
        if (e.type == sdl.EVENT_QUIT) return sdl.APP_SUCCESS;
    }
    return sdl.APP_CONTINUE;
}

fn stop(appstate: ?*anyopaque, result: sdl.AppResult) callconv(.c) void {
    sdl_log.debug("entering stop()", .{});
    _ = appstate;
    _ = result;
}
