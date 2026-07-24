const std = @import("std");

const Clean = struct {
    step: std.Build.Step,
    dirs: []const []const u8,

    fn make(step: *std.Build.Step, options: std.Build.Step.MakeOptions) anyerror!void {
        _ = options;
        const self: *Clean = @fieldParentPtr("step", step);
        const b = step.owner;
        const io = b.graph.io;

        for (self.dirs) |dir| {
            b.build_root.handle.deleteTree(io, dir) catch |err| return step.fail(
                "unable to remove '{s}': {s}",
                .{ dir, @errorName(err) },
            );
        }
    }
};

/// Registers a `clean` step that removes `.zig-cache` and `zig-out`.
/// With `-Dall`, it also removes the `.cmake` native build cache (SDL).
pub fn addCleanStep(b: *std.Build) void {
    const all = b.option(
        bool,
        "all",
        "When cleaning, also remove the .cmake native build cache",
    ) orelse false;

    const dirs: []const []const u8 = if (all)
        &.{ ".zig-cache", "zig-out", ".cmake" }
    else
        &.{ ".zig-cache", "zig-out" };

    const self = b.allocator.create(Clean) catch @panic("OOM");
    self.* = .{
        .step = std.Build.Step.init(.{
            .id = .custom,
            .name = "clean",
            .owner = b,
            .makeFn = Clean.make,
        }),
        .dirs = b.allocator.dupe([]const u8, dirs) catch @panic("OOM"),
    };

    const step = b.step(
        "clean",
        "Remove .zig-cache and zig-out (-Dall also removes .cmake)",
    );
    step.dependOn(&self.step);
}
