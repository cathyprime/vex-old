const std = @import("std");
const Io = std.Io;
const manifest = @import("sdl_deps.zon");

const header_suffixes = [_][]const u8{
    ".h", ".hh", ".hpp", ".hxx", ".h.in", ".h.cmake", ".def",
};
const license_prefixes = [_][]const u8{
    "COPYING", "LICENSE", "LICENCE", "NOTICE", "AUTHORS",
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const cwd = Io.Dir.cwd();

    var failures: usize = 0;
    inline for (@typeInfo(@TypeOf(manifest)).@"struct".fields) |field| {
        const entry = @field(manifest, field.name);
        const dest = "vendor/" ++ field.name;
        const url = try std.fmt.allocPrint(arena, entry.url, .{ .v = entry.version });
        const keeps = comptime kp: {
            var arr: [entry.keep.len][]const u8 = undefined;
            for (entry.keep, 0..) |k, i| arr[i] = k;
            break :kp arr;
        };

        std.debug.print("=== {s} ({s}) ===\n", .{ field.name, entry.version });
        vendorOne(io, arena, cwd, url, dest, &keeps) catch |err| {
            std.debug.print("   FAILED: {s}\n", .{@errorName(err)});
            failures += 1;
        };
    }

    if (failures != 0) {
        std.debug.print("\n{d} dependency(ies) failed\n", .{failures});
        return error.SomeDepsFailed;
    }
    std.debug.print("\nAll SDL dependencies vendored.\n", .{});
}

fn vendorOne(
    io: Io,
    arena: std.mem.Allocator,
    cwd: Io.Dir,
    url: []const u8,
    dest: []const u8,
    keeps: []const []const u8,
) !void {
    const work = try std.fmt.allocPrint(arena, "{s}.work", .{dest});
    cwd.deleteTree(io, work) catch {};
    try cwd.createDirPath(io, work);
    defer cwd.deleteTree(io, work) catch {};

    const tarball = try std.fmt.allocPrint(arena, "{s}/src.tar.gz", .{work});

    std.debug.print("   fetching {s}\n", .{url});
    try run(io, &.{ "curl", "-fsSL", url, "-o", tarball });
    try run(io, &.{ "tar", "xzf", tarball, "-C", work });

    const top = try findTopDir(io, arena, cwd, work);
    const root = try std.fmt.allocPrint(arena, "{s}/{s}", .{ work, top });

    cwd.deleteTree(io, dest) catch {};
    try cwd.createDirPath(io, dest);

    var headers: usize = 0;
    for (keeps) |keep| {
        const src = try std.fmt.allocPrint(arena, "{s}/{s}", .{ root, keep });
        cwd.access(io, src, .{}) catch {
            std.debug.print("   WARN keep-path missing: {s}\n", .{keep});
            continue;
        };
        headers += try copyHeaders(io, arena, cwd, src, dest, keep);
    }

    const licenses = try copyLicenses(io, arena, cwd, root, dest);

    std.debug.print("   OK: {d} header(s), {d} license file(s)\n", .{ headers, licenses });
    if (headers == 0) return error.NoHeaders;
    if (licenses == 0)
        std.debug.print("   WARN: no license file found (headers may carry SPDX notices)\n", .{});
}

fn run(io: Io, argv: []const []const u8) !void {
    var child = std.process.spawn(io, .{
        .argv = argv,
        .stdout = .ignore,
        .stderr = .inherit,
    }) catch |err| {
        std.debug.print("failed to spawn '{s}': {s}\n", .{ argv[0], @errorName(err) });
        return err;
    };
    switch (try child.wait(io)) {
        .exited => |code| if (code != 0) {
            std.debug.print("'{s}' exited with code {d}\n", .{ argv[0], code });
            return error.CommandFailed;
        },
        else => return error.CommandFailed,
    }
}

fn findTopDir(io: Io, arena: std.mem.Allocator, cwd: Io.Dir, work: []const u8) ![]const u8 {
    var dir = try cwd.openDir(io, work, .{ .iterate = true });
    defer dir.close(io);
    var it = dir.iterate();
    while (try it.next(io)) |entry| {
        if (entry.kind == .directory) return arena.dupe(u8, entry.name);
    }
    return error.NoTopDir;
}

fn copyHeaders(
    io: Io,
    arena: std.mem.Allocator,
    cwd: Io.Dir,
    src: []const u8,
    dest: []const u8,
    keep: []const u8,
) !usize {
    var dir = try cwd.openDir(io, src, .{ .iterate = true });
    defer dir.close(io);
    var walker = try dir.walk(arena);
    defer walker.deinit();

    var count: usize = 0;
    while (try walker.next(io)) |entry| {
        if (entry.kind != .file) continue;
        if (!isHeader(entry.basename)) continue;
        const dest_sub = try std.fmt.allocPrint(
            arena,
            "{s}/{s}/{s}",
            .{ dest, keep, entry.path },
        );
        try entry.dir.copyFile(entry.basename, cwd, dest_sub, io, .{ .make_path = true });
        count += 1;
    }
    return count;
}

fn copyLicenses(
    io: Io,
    arena: std.mem.Allocator,
    cwd: Io.Dir,
    root: []const u8,
    dest: []const u8,
) !usize {
    var dir = try cwd.openDir(io, root, .{ .iterate = true });
    defer dir.close(io);
    var it = dir.iterate();

    var count: usize = 0;
    while (try it.next(io)) |entry| {
        if (entry.kind == .file and isLicense(entry.name)) {
            const dest_sub = try std.fmt.allocPrint(arena, "{s}/{s}", .{ dest, entry.name });
            try dir.copyFile(entry.name, cwd, dest_sub, io, .{ .make_path = true });
            count += 1;
        } else if (entry.kind == .directory and std.mem.eql(u8, entry.name, "LICENSES")) {
            count += try copyTree(io, arena, cwd, root, entry.name, dest);
        }
    }
    return count;
}

fn copyTree(
    io: Io,
    arena: std.mem.Allocator,
    cwd: Io.Dir,
    root: []const u8,
    sub: []const u8,
    dest: []const u8,
) !usize {
    const src = try std.fmt.allocPrint(arena, "{s}/{s}", .{ root, sub });
    var dir = try cwd.openDir(io, src, .{ .iterate = true });
    defer dir.close(io);
    var walker = try dir.walk(arena);
    defer walker.deinit();

    var count: usize = 0;
    while (try walker.next(io)) |entry| {
        if (entry.kind != .file) continue;
        const dest_sub = try std.fmt.allocPrint(
            arena,
            "{s}/{s}/{s}",
            .{ dest, sub, entry.path },
        );
        try entry.dir.copyFile(entry.basename, cwd, dest_sub, io, .{ .make_path = true });
        count += 1;
    }
    return count;
}

fn isHeader(name: []const u8) bool {
    for (header_suffixes) |suffix|
        if (std.mem.endsWith(u8, name, suffix)) return true;
    return false;
}

fn isLicense(name: []const u8) bool {
    for (license_prefixes) |prefix|
        if (std.ascii.startsWithIgnoreCase(name, prefix)) return true;
    return false;
}
