const std = @import("std");
const Io = std.Io;

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    var fwriter: Io.File.Writer = .init(.stdout(), io, &.{});
    const writer = &fwriter.interface;

    try writer.writeAll("Hello, World!\n");
    try writer.flush();
}
