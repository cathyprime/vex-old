const std = @import("std");

const Binding_Opts = struct {
    name: []const u8,
    prefix: []const u8,
    header: std.Build.LazyPath,
    include: std.Build.LazyPath,
};

pub fn c_binding(b: *std.Build, strip_tool: *std.Build.Step.Compile, target: std.Build.ResolvedTarget, opts: Binding_Opts) *std.Build.Module {
    const translate_c = b.addTranslateC(.{
        .root_source_file = opts.header,
        .target = target,
        .optimize = .ReleaseFast,
        .link_libc = true,
    });
    translate_c.addIncludePath(opts.include);

    const import_name = b.fmt("{s}_c", .{opts.name});
    const strip_run = b.addRunArtifact(strip_tool);
    strip_run.addFileArg(translate_c.getOutput());
    strip_run.addArg(b.fmt("--import-name={s}", .{import_name}));
    strip_run.addArg(b.fmt("--prefix={s}", .{opts.prefix}));
    strip_run.addArg("--output");
    const stripped = strip_run.addOutputFileArg(b.fmt("{s}.zig", .{opts.name}));

    return b.createModule(.{
        .root_source_file = stripped,
        .target = target,
        .optimize = .ReleaseFast,
        .imports = &.{
            .{ .name = import_name, .module = translate_c.createModule() },
        },
    });
}
