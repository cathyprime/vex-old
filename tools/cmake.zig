const std = @import("std");
const builtin = @import("builtin");

const toolchain_contents =
    \\set(CMAKE_C_COMPILER   zig cc)
    \\set(CMAKE_CXX_COMPILER zig c++)
    \\
    \\set(CMAKE_C_COMPILER_ID   Clang)
    \\set(CMAKE_CXX_COMPILER_ID Clang)
    \\
;

pub const Meta = struct {
    name: []const u8,
    build_dir: []const u8,
    artifact: []const u8,
    cache_marker: []const u8 = "CMakeCache.txt",
};

pub const Builder = struct {
    meta: Meta,
    configure_argv: []const []const u8 = &.{},
    build_argv: []const []const u8 = &.{},

    pub fn configure(self: Builder, argv: []const []const u8) Builder {
        var b = self;
        b.configure_argv = argv;
        return b;
    }

    pub fn build(self: Builder, argv: []const []const u8) Builder {
        var b = self;
        b.build_argv = argv;
        return b;
    }

    pub fn create(self: Builder, b: *std.Build, ci: bool) *Step {
        const wf = b.addWriteFiles();
        const toolchain = wf.add("zig-toolchain.cmake", toolchain_contents);
        const step = b.allocator.create(Step) catch @panic("OOM");
        step.* = .{
            .step = std.Build.Step.init(.{
                .id = .custom,
                .name = self.meta.name,
                .owner = b,
                .makeFn = Step.make,
            }),
            .output = .{ .step = &step.step },
            .ci = ci,
            .meta = self.meta,
            .configure_argv = b.allocator.dupe([]const u8, self.configure_argv) catch @panic("OOM"),
            .build_argv = b.allocator.dupe([]const u8, self.build_argv) catch @panic("OOM"),
            .toolchain = toolchain,
        };
        toolchain.addStepDependencies(&step.step);
        return step;
    }
};

pub fn Cmake(meta: Meta) Builder {
    return .{ .meta = meta };
}

pub const Step = struct {
    step: std.Build.Step,
    output: std.Build.GeneratedFile,
    ci: bool,
    meta: Meta,
    configure_argv: []const []const u8,
    build_argv: []const []const u8,
    toolchain: std.Build.LazyPath,

    pub fn lazyPath(self: *Step) std.Build.LazyPath {
        return .{ .generated = .{ .file = &self.output } };
    }

    fn make(step: *std.Build.Step, options: std.Build.Step.MakeOptions) anyerror!void {
        const self: *Step = @fieldParentPtr("step", step);
        const b = step.owner;
        const io = b.graph.io;

        const artifact_path = b.pathJoin(&.{ self.meta.build_dir, self.meta.artifact });

        if (b.build_root.handle.access(io, artifact_path, .{})) |_| {
            self.output.path = b.pathFromRoot(artifact_path);
            return;
        } else |_| {}

        const cache_path = b.pathJoin(&.{ self.meta.build_dir, self.meta.cache_marker });
        const need_configure = if (b.build_root.handle.access(io, cache_path, .{})) |_| false else |_| true;

        options.progress_node.setEstimatedTotalItems(if (need_configure) 2 else 1);

        if (need_configure) {
            const path = self.toolchain.getPath2(b, step);
            const abs = b.build_root.join(b.allocator, &.{path}) catch @panic("OOM");
            const flag = b.fmt("-DCMAKE_TOOLCHAIN_FILE={s}", .{abs});

            const extra: []const []const u8 = if (builtin.os.tag == .windows)
                &.{ flag, "-G", "Ninja" }
            else
                &.{flag};

            const argv = b.allocator.alloc([]const u8, self.configure_argv.len + extra.len) catch @panic("OOM");
            @memcpy(argv[0..self.configure_argv.len], self.configure_argv);
            @memcpy(argv[self.configure_argv.len..], extra);
            try run(step, options, argv, "configure", self.ci);
        }

        try run(step, options, self.build_argv, "build", self.ci);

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
