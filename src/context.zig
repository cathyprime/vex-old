const std = @import("std");

pub const Context = struct {
    writer: *std.Io.Writer = undefined,
    count: u8 = 0
};
