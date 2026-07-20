const std = @import("std");
const sdl = @import("sdl");
const log = @import("logger.zig");
const callbacks = @import("callbacks.zig");

const Context = @import("context.zig").Context;
const build_mode = @import("builtin").mode;

const Io = std.Io;

var backing_allocator: union(enum) {
    debug: std.heap.DebugAllocator(.{}),
    release: void,
} = if (build_mode == .Debug or build_mode == .ReleaseSafe) .{ .debug = .init }
    else .release;

pub const std_options: std.Options = .{
    .log_level = switch (build_mode) {
        .Debug => .debug,
        .ReleaseSafe, .ReleaseFast, .ReleaseSmall => .warn,
    },
    .log_scope_levels = &.{
        .{ .scope = .sdl, .level = .info },
    },
    .logFn = log.logger,
};

pub fn main(init: std.process.Init) u8 {
    var buffer: [1024]u8 = undefined;
    var w: std.Io.File.Writer = .init(.stdout(), init.io, &buffer);
    defer log.flush();

    const mode = std.Io.Terminal.Mode.detect(
        init.io, .stdout(),
        if (init.environ_map.get("NO_COLOR")) |v| v.len > 0 else false,
        if (init.environ_map.get("CLICOLOR_FORCE")) |v| v.len > 0 else false,
    ) catch .no_color;

    log.init(init.io, .{
        .writer = &w.interface,
        .mode = mode,
    });

    return @intCast(sdl.RunApp(0, null, SDL_callback, null));
}

fn SDL_callback(argc: c_int, argv: [*c][*c]u8) callconv(.c) c_int {
    return sdl.EnterAppMainCallbacks(
        argc, argv,
        start, tick, onEvent, deinit
    );
}

inline fn ctxFrom(appstate: ?*anyopaque) *Context {
    return @ptrCast(@alignCast(appstate.?));
}

inline fn shouldAppStop(keep_running: bool) sdl.AppResult {
    return if (keep_running) sdl.APP_CONTINUE else sdl.APP_SUCCESS;
}

fn start(appstate: ?*?*anyopaque, argc: c_int, argv: ?[*]?[*]u8) callconv(.c) sdl.AppResult {
    _ = argc;
    _ = argv;

    const allocator = switch (backing_allocator) {
        .debug   => |*dbg_alloc| dbg_alloc.allocator(),
        .release => std.heap.smp_allocator,
    };
    const ctx = allocator.create(Context) catch return sdl.APP_FAILURE;
    ctx.* = .{ .allocator = allocator };
    appstate.?.* = ctx;

    const keep_running = callbacks.init(ctx)
        catch return sdl.APP_FAILURE;

    return shouldAppStop(keep_running);
}

fn tick(appstate: ?*anyopaque) callconv(.c) sdl.AppResult {
    const ctx = ctxFrom(appstate);

    const keep_running = callbacks.tick(ctx)
        catch return sdl.APP_FAILURE;

    return shouldAppStop(keep_running);
}

fn onEvent(appstate: ?*anyopaque, event: ?*sdl.Event) callconv(.c) sdl.AppResult {
    const ctx = ctxFrom(appstate);

    const keep_running = if (event) |ev|
        callbacks.onEvent(ctx, ev)
            catch return sdl.APP_FAILURE
        else true;

    return shouldAppStop(keep_running);
}

fn deinit(appstate: ?*anyopaque, result: sdl.AppResult) callconv(.c) void {
    callbacks.deinit(ctxFrom(appstate), result);

    const ctx = ctxFrom(appstate);
    const allocator = ctx.allocator;
    allocator.destroy(ctx);

    switch (backing_allocator) {
        .release => {},
        .debug   => |*dbg_alloc| switch (dbg_alloc.deinit()) {
            .ok   => std.log.info("no leaks detected :)", .{}),
            .leak => std.log.err("some memory has leaked", .{}),
        },
    }
}
