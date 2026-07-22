const std = @import("std");
const Color = std.Io.Terminal.Color;

var g_io: std.Io = undefined;
var term: std.Io.Terminal = undefined;
var ready: bool = false;
var mutex: std.Io.Mutex = .init;

fn pushLevel(comptime level: std.log.Level) void {
    const prefix = switch (level) {
        .err   => .{ "[error]", Color.red     },
        .warn  => .{ "[warn]", Color.yellow   },
        .info  => .{ "[info]", Color.green    },
        .debug => .{ "[debug]", Color.magenta },
    };

    term.setColor(prefix[1]) catch return;
    term.writer.print("{s}", .{ prefix[0] }) catch return;
    term.setColor(.reset) catch return;
}

pub fn init(io: ?std.Io, terminal: std.Io.Terminal) void {
    if (io) |i| {
        g_io = i;
    }

    term = terminal;
    ready = true;
}

pub fn logger(comptime level: std.log.Level, comptime scope: @EnumLiteral(), comptime fmt: []const u8, args: anytype) void {
    if (!ready) return;
    mutex.lockUncancelable(g_io);
    defer mutex.unlock(g_io);

    loggerImpl(level, scope, fmt, args) catch {};
}

pub fn flush() void {
    if (!ready) return;
    term.writer.flush() catch {};
}

fn loggerImpl(comptime level: std.log.Level, comptime scope: @EnumLiteral(), comptime fmt: []const u8, args: anytype) !void {
    pushLevel(level);

    if (scope != .default) {
        try term.writer.print("(" ++ @tagName(scope) ++ ")", .{});
    }

    try term.writer.print(" :: ", .{});
    try term.writer.print(fmt, args);
    try term.writer.print("\n", .{});

    switch (level) {
        .err, .warn => try term.writer.flush(),
        else => {},
    }
}
