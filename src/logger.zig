const std = @import("std");
const Color = std.Io.Terminal.Color;

const Writer = union(enum) {
    term: std.Io.Terminal,
    writer: *std.Io.Writer,

    fn setColor(self: *Writer, color: std.Io.Terminal.Color) void {
        switch (self.*) {
            .writer => {},
            .term => |t| t.setColor(color) catch {},
        }
    }

    fn print(self: *Writer, comptime fmt: []const u8, args: anytype) void {
        switch (self.*) {
            .writer => |w| w.print(fmt, args) catch {},
            .term => |t| t.writer.print(fmt, args) catch {},
        }
    }

    fn flush(self: *Writer) void {
        switch (self.*) {
            .writer => |w| w.flush() catch {},
            .term => |t| t.writer.flush() catch {},
        }
    }
};

var g_io: ?std.Io = null;
var writer: ?Writer = null;
var mutex: std.Io.Mutex = .init;

fn pushLevel(comptime level: std.log.Level) void {
    if (writer == null) return;
    const prefix = switch (level) {
        .err   => .{ "[error]", Color.red     },
        .warn  => .{ "[warn]", Color.yellow   },
        .info  => .{ "[info]", Color.green    },
        .debug => .{ "[debug]", Color.magenta },
    };

    writer.?.setColor(prefix[1]);
    writer.?.print("{s}", .{ prefix[0] });
    writer.?.setColor(.reset);
}

pub fn init(io: ?std.Io, w: anytype) void {
    if (io) |i| {
        g_io = i;
    }
    const X = @TypeOf(w);
    if (comptime compatibleStruct(std.Io.Terminal, X)) {
        writer = .{ .term = coerceStruct(std.Io.Terminal, w) };
        return;
    }
    if (comptime compatibleStruct(*std.Io.Writer, X)) {
        writer = .{ .writer = w };
        return;
    }
    @compileError("std.Io.Terminal or *std.Io.Writer expected, got: " ++ @typeName(X));
}

pub fn logger(comptime level: std.log.Level, comptime scope: @EnumLiteral(), comptime fmt: []const u8, args: anytype) void {
    if (g_io == null) return;
    mutex.lockUncancelable(g_io.?);
    defer mutex.unlock(g_io.?);

    if (writer == null) return;
    loggerImpl(level, scope, fmt, args) catch {};
}

pub fn flush() void {
    if (writer == null) return;
    writer.?.flush();
}

fn loggerImpl(comptime level: std.log.Level, comptime scope: @EnumLiteral(), comptime fmt: []const u8, args: anytype) !void {
    if (writer == null) return;
    pushLevel(level);

    if (scope != .default) {
        writer.?.print("(" ++ @tagName(scope) ++ ")", .{});
    }

    writer.?.print(" :: ", .{});
    writer.?.print(fmt, args);
    writer.?.print("\n", .{});

    switch (level) {
        .err, .warn => writer.?.flush(),
        else => {},
    }
}

fn compatibleStruct(comptime T: type, comptime X: type) bool {
    if (X == T) return true;

    const t_info = @typeInfo(T);
    const x_info = @typeInfo(X);

    if (t_info != .@"struct" or x_info != .@"struct") return false;
    inline for (t_info.@"struct".fields) |field| {
        if (!@hasField(X, field.name)) return false;
    }
    return true;
}

fn coerceStruct(comptime T: type, got: anytype) T {
    if (@TypeOf(got) == T) return got;
    var result: T = undefined;
    inline for (@typeInfo(T).@"struct".fields) |field| {
        @field(result, field.name) = @field(got, field.name);
    }
    return result;
}
