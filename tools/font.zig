const std = @import("std");
const builtin = @import("builtin");

const default_font_path = "/usr/share/fonts/TTF/Iosevka-Regular.ttc";

const font_extensions = [_][]const u8{ ".ttc", ".ttf", ".otf" };

fn fontDirs() []const []const u8 {
    return switch (builtin.os.tag) {
        .windows => &.{
            "C:\\Windows\\Fonts",
        },
        .macos => &.{
            "/System/Library/Fonts",
            "/Library/Fonts",
        },
        else => &.{
            "/usr/share/fonts",
            "/usr/local/share/fonts",
        },
    };
}

fn hasFontExtension(name: []const u8) bool {
    for (font_extensions) |ext| {
        if (std.ascii.endsWithIgnoreCase(name, ext)) return true;
    }
    return false;
}

fn searchDir(b: *std.Build, dir_path: []const u8, needle: []const u8) ?[]const u8 {
    const io = b.graph.io;
    var dir = std.Io.Dir.openDirAbsolute(io, dir_path, .{ .iterate = true }) catch return null;
    defer dir.close(io);

    var walker = dir.walk(b.allocator) catch return null;
    defer walker.deinit();

    while (walker.next(io) catch return null) |entry| {
        if (entry.kind != .file) continue;
        if (!hasFontExtension(entry.basename)) continue;
        if (std.ascii.indexOfIgnoreCase(entry.basename, needle) == null) continue;
        return b.pathJoin(&.{ dir_path, entry.path });
    }
    return null;
}

pub fn resolveFontPath(b: *std.Build) []const u8 {
    if (b.option(
        []const u8,
        "font-path",
        "Absolute path to the font file to load at runtime",
    )) |explicit| return explicit;

    for (fontDirs()) |dir| {
        if (searchDir(b, dir, "Iosevka")) |found| return found;
    }
    return default_font_path;
}

pub fn addFontOptions(b: *std.Build) *std.Build.Module {
    const options = b.addOptions();
    options.addOption([:0]const u8, "path", b.allocator.dupeZ(u8, resolveFontPath(b)) catch @panic("OOM"));
    return options.createModule();
}
