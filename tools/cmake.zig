const std = @import("std");

pub const Options = struct {
    name: []const u8,
    build_dir: []const u8,
    artifact: []const u8,
    configure_argv: []const []const u8,
    build_argv: []const []const u8,
    cache_marker: []const u8 = "CMakeCache.txt",
};

pub fn Cmake(comptime opts: Options) type {
    return struct {
        step: std.Build.Step,
        output: std.Build.GeneratedFile,
        ci: bool,

        const Self = @This();

        pub fn create(b: *std.Build, ci: bool) *Self {
            const self = b.allocator.create(Self) catch @panic("OOM");
            self.* = .{
                .step = std.Build.Step.init(.{
                    .id = .custom,
                    .name = opts.name,
                    .owner = b,
                    .makeFn = make,
                }),
                .output = .{ .step = &self.step },
                .ci = ci,
            };
            return self;
        }

        pub fn lazyPath(self: *Self) std.Build.LazyPath {
            return .{ .generated = .{ .file = &self.output } };
        }

        fn make(step: *std.Build.Step, options: std.Build.Step.MakeOptions) anyerror!void {
            const self: *Self = @fieldParentPtr("step", step);
            const b = step.owner;
            const io = b.graph.io;

            const artifact_path = b.pathJoin(&.{ opts.build_dir, opts.artifact });

            if (b.build_root.handle.access(io, artifact_path, .{})) |_| {
                self.output.path = b.pathFromRoot(artifact_path);
                return;
            } else |_| {}

            const cache_path = b.pathJoin(&.{ opts.build_dir, opts.cache_marker });
            const need_configure = if (b.build_root.handle.access(io, cache_path, .{})) |_| false else |_| true;

            options.progress_node.setEstimatedTotalItems(if (need_configure) 2 else 1);

            if (need_configure) {
                try run(step, options, opts.configure_argv, "configure", self.ci);
            }

            try run(step, options, opts.build_argv, "build", self.ci);

            self.output.path = b.pathFromRoot(artifact_path);
        }

        fn run(
            step: *std.Build.Step,
            options: std.Build.Step.MakeOptions,
            argv: []const []const u8,
            label: []const u8,
            ci: bool,
        ) !void {
            const b = step.owner;
            const io = b.graph.io;

            var child = std.process.spawn(io, .{
                .argv = argv,
                .stdout = if (ci) .inherit else .pipe,
                .stderr = if (ci) .inherit else .ignore,
            }) catch |err| return step.fail(
                "unable to spawn '{s}': {s}",
                .{ argv[0], @errorName(err) },
            );

            const node = options.progress_node.start(label, 0);
            defer node.end();

            const detail = node.start("", 0);
            defer detail.end();

            if (child.stdout) |stdout_file| {
                const buffer = b.allocator.alloc(u8, 1 << 20) catch @panic("OOM");
                defer b.allocator.free(buffer);
                var file_reader = stdout_file.readerStreaming(io, buffer);
                const reader = &file_reader.interface;
                while (true) {
                    const line = reader.takeDelimiter('\n') catch break orelse break;
                    updateProgress(node, detail, line);
                }
            }

            const term = child.wait(io) catch |err| return step.fail(
                "'{s}' failed while running: {s}",
                .{ argv[0], @errorName(err) },
            );

            switch (term) {
                .exited => |code| if (code != 0) return step.fail(
                    "'{s}' exited with code {d}",
                    .{ argv[0], code },
                ),
                else => return step.fail(
                    "'{s}' terminated unexpectedly",
                    .{argv[0]},
                ),
            }
        }

        fn updateProgress(count_node: std.Progress.Node, detail_node: std.Progress.Node, line: []const u8) void {
            const trimmed = std.mem.trim(u8, line, " \r\t");
            if (trimmed.len == 0) return;

            if (trimmed[0] == '[') {
                if (std.mem.indexOfScalar(u8, trimmed, ']')) |close| {
                    const inside = trimmed[1..close];
                    if (std.mem.indexOfScalar(u8, inside, '/')) |slash| {
                        const cur = std.fmt.parseInt(usize, std.mem.trim(u8, inside[0..slash], " "), 10) catch 0;
                        const total = std.fmt.parseInt(usize, std.mem.trim(u8, inside[slash + 1 ..], " "), 10) catch 0;
                        if (total != 0) {
                            count_node.setEstimatedTotalItems(total);
                            count_node.setCompletedItems(cur);
                        }
                        detail_node.setName(std.mem.trim(u8, trimmed[close + 1 ..], " "));
                        return;
                    }
                }
            }

            setDetail(detail_node, trimmed);
        }

        fn setDetail(detail_node: std.Progress.Node, text: []const u8) void {
            var s = text;
            if (std.mem.startsWith(u8, s, "--")) s = s[2..];
            s = std.mem.trim(u8, s, " \r\t");

            var buf: [std.Progress.Node.max_name_len]u8 = undefined;
            var i: usize = 0;
            var prev_space = false;
            for (s) |c| {
                if (i >= buf.len) break;
                const is_space = c == ' ' or c == '\t';
                if (is_space) {
                    if (prev_space) continue;
                    buf[i] = ' ';
                    i += 1;
                    prev_space = true;
                } else {
                    buf[i] = c;
                    i += 1;
                    prev_space = false;
                }
            }

            detail_node.setName(buf[0..i]);
        }
    };
}
