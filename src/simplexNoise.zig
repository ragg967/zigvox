const std = @import("std");
const permutationTable: [256]u16 = .{ 139, 183, 193, 205, 216, 238, 110, 218, 35, 187, 177, 2, 100, 61, 110, 195, 22, 100, 229, 191, 0, 86, 52, 138, 116, 237, 5, 130, 47, 177, 91, 70, 130, 87, 169, 204, 95, 75, 235, 137, 225, 198, 172, 233, 122, 211, 162, 53, 224, 116, 15, 238, 125, 108, 31, 101, 70, 172, 9, 195, 195, 188, 15, 142, 235, 5, 113, 119, 23, 145, 78, 175, 37, 90, 211, 116, 209, 162, 226, 107, 79, 99, 131, 190, 151, 234, 171, 24, 114, 147, 237, 233, 170, 143, 97, 23, 151, 234, 105, 166, 250, 52, 17, 254, 197, 9, 1, 6, 15, 0, 76, 76, 73, 172, 12, 141, 230, 74, 78, 166, 118, 231, 140, 90, 83, 67, 188, 193, 91, 77, 213, 92, 241, 92, 180, 208, 33, 104, 209, 51, 59, 45, 101, 246, 189, 207, 81, 58, 58, 133, 168, 250, 120, 168, 163, 7, 160, 88, 6, 46, 55, 202, 189, 177, 36, 72, 189, 22, 191, 136, 58, 236, 55, 124, 208, 216, 56, 38, 55, 84, 105, 1, 212, 79, 223, 177, 252, 171, 41, 88, 162, 171, 173, 131, 74, 142, 163, 84, 244, 74, 112, 230, 7, 9, 84, 210, 128, 141, 3, 192, 6, 29, 31, 251, 100, 61, 175, 179, 133, 199, 50, 215, 147, 212, 6, 168, 223, 8, 115, 159, 202, 100, 22, 69, 235, 72, 225, 149, 255, 66, 162, 1, 66, 177, 15, 56, 109, 115, 141, 122, 233, 29, 174, 13, 41, 262 };

// FIX 1: `y: 32` → `y: f32`
// FIX 2: `or` → `else` in all if-expressions
// FIX 3: `h & 1` / `h & 2` → `h & 1 != 0` / `h & 2 != 0`
pub fn gradient(hashIn: i32, x: f32, y: f32) f32 {
    const h: i32 = hashIn & 0x3F;
    const u: f32 = if (h < 4) x else y;
    const v: f32 = if (h < 4) y else x;
    return (if (h & 1 != 0) -u else u) + (if (h & 2 != 0) -2.0 * v else 2.0 * v);
}

// FIX 6: mask index to 0xFF and cast to usize for safe table lookup
pub inline fn hash(i: i32) u16 {
    return permutationTable[@as(usize, @intCast(i & 0xFF))];
}

pub fn simplexNoise(x: f32, y: f32) f32 {
    var n0: f32 = undefined;
    var n1: f32 = undefined;
    var n2: f32 = undefined;
    const F2: f32 = 0.366025403;
    const G2: f32 = 0.211324865;
    const s: f32 = (x + y) * F2;
    const xs: f32 = x + s;
    const ys: f32 = y + s;
    // FIX 4: cast @floor result to i32
    const i: i32 = @as(i32, @intFromFloat(@floor(xs)));
    const j: i32 = @as(i32, @intFromFloat(@floor(ys)));
    const t: f32 = @as(f32, @floatFromInt(i + j)) * G2;
    const X0: f32 = @as(f32, @floatFromInt(i)) - t;
    const Y0: f32 = @as(f32, @floatFromInt(j)) - t;
    const x0: f32 = x - X0;
    const y0: f32 = y - Y0;
    var @"i1": i32 = undefined;
    var j1: i32 = undefined;
    if (x0 > y0) {
        @"i1" = 1;
        j1 = 0;
    } else {
        @"i1" = 0;
        j1 = 1;
    }
    const x1: f32 = x0 - @as(f32, @floatFromInt(@"i1")) + G2;
    const y1: f32 = y0 - @as(f32, @floatFromInt(j1)) + G2;
    const x2: f32 = x0 - 1.0 + 2.0 * G2;
    const y2: f32 = y0 - 1.0 + 2.0 * G2;
    const gi0: i32 = @as(i32, hash(i + @as(i32, hash(j))));
    // FIX 5: `i1` → `@"i1"`
    const gi1: i32 = @as(i32, hash(i + @"i1" + @as(i32, hash(j + j1))));
    const gi2: i32 = @as(i32, hash(i + 1 + @as(i32, hash(j + 1))));
    var t0: f32 = 0.5 - x0 * x0 - y0 * y0;
    if (t0 < 0.0) {
        n0 = 0.0;
    } else {
        t0 *= t0;
        n0 = t0 * t0 * gradient(gi0, x0, y0);
    }
    var t1: f32 = 0.5 - x1 * x1 - y1 * y1;
    if (t1 < 0.0) {
        n1 = 0.0;
    } else {
        t1 *= t1;
        n1 = t1 * t1 * gradient(gi1, x1, y1);
    }
    var t2: f32 = 0.5 - x2 * x2 - y2 * y2;
    if (t2 < 0.0) {
        n2 = 0.0;
    } else {
        // FIX 7: `t2 *= 2` → `t2 *= t2`
        t2 *= t2;
        n2 = t2 * t2 * gradient(gi2, x2, y2);
    }
    return 45.23065 * (n0 + n1 + n2);
}
