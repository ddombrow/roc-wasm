//! Minimal wasm32 host for a Roc app.
//! Imports `env.js_print` / `env.js_panic` from JavaScript, exports `wasm_main`,
//! which runs the app and returns its exit code.
const std = @import("std");

extern "env" fn js_print(ptr: [*]const u8, len: usize) void;
extern "env" fn js_panic(ptr: [*]const u8, len: usize) noreturn;

pub const panic = std.debug.FullPanic(struct {
    fn f(msg: []const u8, _: ?usize) noreturn {
        js_panic(msg.ptr, msg.len);
    }
}.f);

// ---- RocStr (3 words; small strings stored inline, flagged by high bit of last byte)
const RocStr = extern struct {
    bytes: ?[*]u8,
    capacity_or_alloc_ptr: usize,
    length: usize,

    fn asSlice(self: *const RocStr) []const u8 {
        if (@as(isize, @bitCast(self.length)) < 0) {
            const raw: [*]const u8 = @ptrCast(self);
            const n = raw[@sizeOf(RocStr) - 1] & 0x7f;
            return raw[0..n];
        }
        return self.bytes.?[0..self.length];
    }
};

// ---- RocList (3 words). An empty list is all zeros.
const RocList = extern struct {
    bytes: ?[*]u8,
    length: usize,
    capacity_or_alloc_ptr: usize,
};

// ---- Allocator: size-prefixed so dealloc (which gets no length) can free.
const gpa = std.heap.wasm_allocator;
const header = 16; // >= any alignment Roc asks for on wasm32

fn rocAlloc(len: usize, alignment: usize) callconv(.c) ?*anyopaque {
    _ = alignment;
    const mem = gpa.alignedAlloc(u8, .@"16", len + header) catch return null;
    std.mem.writeInt(usize, mem[0..@sizeOf(usize)], len + header, .little);
    return mem.ptr + header;
}

fn base(ptr: *anyopaque) []align(16) u8 {
    const p: [*]align(16) u8 = @alignCast(@as([*]u8, @ptrCast(ptr)) - header);
    const total = std.mem.readInt(usize, p[0..@sizeOf(usize)], .little);
    return p[0..total];
}

fn rocDealloc(ptr: *anyopaque, alignment: usize) callconv(.c) void {
    _ = alignment;
    gpa.free(base(ptr));
}

fn rocRealloc(ptr: *anyopaque, new_len: usize, alignment: usize) callconv(.c) ?*anyopaque {
    const old = base(ptr);
    const new_ptr = rocAlloc(new_len, alignment) orelse return null;
    const keep = @min(old.len - header, new_len);
    @memcpy(@as([*]u8, @ptrCast(new_ptr))[0..keep], old[header..][0..keep]);
    gpa.free(old);
    return new_ptr;
}

fn rocDbg(bytes: [*]const u8, len: usize) callconv(.c) void {
    js_print(bytes, len);
}

fn rocCrashed(bytes: [*]const u8, len: usize) callconv(.c) void {
    js_panic(bytes, len);
}

comptime {
    @export(&rocAlloc, .{ .name = "roc_alloc" });
    @export(&rocDealloc, .{ .name = "roc_dealloc" });
    @export(&rocRealloc, .{ .name = "roc_realloc" });
    @export(&rocDbg, .{ .name = "roc_dbg" });
    @export(&rocDbg, .{ .name = "roc_expect_failed" });
    @export(&rocCrashed, .{ .name = "roc_crashed" });
}

// ---- Hosted functions (names match the `hosted` block in main.roc)
export fn roc_echo(str: RocStr) callconv(.c) void {
    const s = str.asSlice();
    js_print(s.ptr, s.len);
}

// ---- Entry point
extern fn roc_main(args: RocList) callconv(.c) i32;

/// Runs the app with no arguments and returns its exit code.
export fn wasm_main() i32 {
    return roc_main(.{ .bytes = null, .length = 0, .capacity_or_alloc_ptr = 0 });
}
