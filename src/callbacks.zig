const ft = @import ("freetype");
const std = @import("std");
const sdl = @import("sdl");

const Context = @import("context.zig").Context;
const log = std.log.scoped(.sdl);

const iosevka = "/usr/share/fonts/TTF/Iosevka-Regular.ttc";

const text = [_][]const u8 { "This is line 1", "This is line 2" };

inline fn writeSDLError() void {
    log.err("{s}", .{ sdl.GetError() });
}

const Init = error {
    sdl, freetype
};

inline fn sdl_check(ok: bool) Init!void {
    if (!ok) {
        writeSDLError();
        return Init.sdl;
    }
}

inline fn ft_check(code: c_int) Init!void {
    if (code != 0) {
        return Init.freetype;
    }
}

pub fn init(ctx: *Context) !bool {
    log.debug("init", .{});
    try sdl_check(sdl.Init(sdl.INIT_VIDEO));

    try sdl_check(sdl.CreateWindowAndRenderer(
        "vex", 640, 480,
        sdl.WINDOW_RESIZABLE,
        &ctx.window, &ctx.renderer
    ));

    try ft_check(ft.Init_FreeType(&ctx.freetype));
    try ft_check(ft.New_Face(ctx.freetype.?, iosevka, 0, &ctx.font_face));
    try ft_check(ft.Set_Pixel_Sizes(ctx.font_face, 0, 18));

    return true;
}

inline fn to_size(i: c_int) usize {
    return @as(usize, @intCast(i));
}

inline fn to_cint(i: u32) c_int {
    return @as(c_int, @intCast(i));
}

const Pixel = packed struct(u32) {
    r: u8,
    g: u8,
    b: u8,
    a: u8,
};

pub fn tick(ctx: *Context) !bool {
    var arena: std.heap.ArenaAllocator = .init(ctx.allocator);
    defer arena.deinit();
    const allocator = arena.allocator();
    const line_height = ctx.font_face.*.size.*.metrics.height >> 6;

    var pen: struct { x: i64, y: i64 } = .{
        .x = 0,
        .y = 0 + (ctx.font_face.*.size.*.metrics.ascender >> 6)
    };
    try sdl_check(sdl.SetRenderDrawColor(ctx.renderer, 0, 0, 0, 255));
    try sdl_check(sdl.RenderClear(ctx.renderer));

    const line_fmt = "This is line {d}";
    var buf: [16]u8 = undefined;
    var height: i32 = undefined;
    try sdl_check(sdl.GetWindowSize(ctx.window, null, &height));

    const line_amount: usize = @ceil(
        @as(f32, @floatFromInt(height)) / @as(f32, @floatFromInt(line_height))
    );

    for (0..line_amount) |i| {
        const line = try std.fmt.bufPrint(&buf, line_fmt, .{i+1});
        defer pen.x = 0;
        defer pen.y += line_height;
        for (line) |ch| {
            try ft_check(ft.Load_Char(ctx.font_face, ch, ft.LOAD_RENDER));
            const slot: ft.GlyphSlot = ctx.font_face.*.glyph;
            const bmp: *ft.Bitmap = &slot.*.bitmap;
            const w: u32 = bmp.*.width;
            const h: u32 = bmp.*.rows;

            if (w != 0 and h != 0) {
                var pixels: []Pixel = try allocator.alloc(Pixel, w * h);
                for (0..h) |y| for (0..w) |x| {
                    const a: u8 = bmp.*.buffer[y * to_size(bmp.*.pitch) + x];
                    pixels[y * w + x] = .{
                        .r = 255,
                        .g = 255,
                        .b = 255,
                        .a = a,
                    };
                };

                const tex: *sdl.Texture = sdl.CreateTexture(
                    ctx.renderer, sdl.PIXELFORMAT_RGBA32,
                    sdl.TEXTUREACCESS_STATIC, to_cint(w), to_cint(h)
                ) orelse {
                    writeSDLError();
                    return Init.sdl;
                };
                defer sdl.DestroyTexture(tex);

                try sdl_check(sdl.SetTextureBlendMode(tex, sdl.BLENDMODE_BLEND));
                try sdl_check(sdl.UpdateTexture(tex, null, pixels.ptr, to_cint(w * 4)));

                const dst: sdl.FRect = .{
                    .x = @floatFromInt(pen.x + @as(i64, slot.*.bitmap_left)),
                    .y = @floatFromInt(pen.y - @as(i64, slot.*.bitmap_top)),
                    .w = @floatFromInt(w),
                    .h = @floatFromInt(h),
                };

                try sdl_check(sdl.RenderTexture(ctx.renderer, tex, null, &dst));
            }
            pen.x += slot.*.advance.x >> 6;
        }
    }

    try sdl_check(sdl.RenderPresent(ctx.renderer));

    return true;
}

pub fn onEvent(ctx: *Context, event: *sdl.Event) !bool {
    _ = ctx;
    if (event.type == sdl.EVENT_QUIT)
        return false;
    return true;
}

pub fn deinit(ctx: *Context, result: sdl.AppResult) void {
    _ = result;
    log.debug("deinit", .{});

    if (ctx.window) |w|
        sdl.DestroyWindow(w);

    if (ctx.renderer) |r|
        sdl.DestroyRenderer(r);

    if (ctx.freetype) |lib|
        ft_check(ft.Done_FreeType(lib)) catch {};
}
