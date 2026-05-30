const std = @import("std");
const rl = @import("raylib");
const noise = @import("simplexNoise.zig");
//teeee :3

pub const VoxelChunkSize: [3]u32 = .{ 16, 16, 16 };
pub const VoxelWorldSize: [2]u32 = .{ 2, 2 };

const Voxel = struct {
    id: usize,

    fn drawWire(self: Voxel, position: rl.Vector3) void {
        switch (self.id) {
            0 => rl.drawCubeWires(position, 1, 1, 1, .blue),
            1 => rl.drawCubeWires(position, 1, 1, 1, .green),
            2 => rl.drawCubeWires(position, 1, 1, 1, .brown),
            3 => rl.drawCubeWires(position, 1, 1, 1, .gray),
            else => unreachable,
        }
    }

    fn draw(self: Voxel, position: rl.Vector3) void {
        switch (self.id) {
            0 => {},
            1 => rl.drawCube(position, 1, 1, 1, .green),
            2 => rl.drawCube(position, 1, 1, 1, .brown),
            3 => rl.drawCube(position, 1, 1, 1, .gray),
            else => unreachable,
        }
    }
};

pub const VoxelChunk = struct {
    data: []Voxel,
    position: rl.Vector3,

    fn init(self: *VoxelChunk) void {
        for (0..VoxelChunkSize[0]) |x| {
            for (0..VoxelChunkSize[2]) |z| {
                // sample noise using world-space x/z + chunk offset
                const fx: f32 = (@as(f32, @floatFromInt(x)) + self.position.x) * 0.1;
                const fz: f32 = (@as(f32, @floatFromInt(z)) + self.position.z) * 0.1;
                const n = noise.simplexNoise(fx, fz); // -1 to 1

                // map noise to a surface height within the chunk
                const surfaceHeight: usize = @intFromFloat((n + 1.0) / 2.0 * @as(f32, @floatFromInt(VoxelChunkSize[1] - 2)) + 1.0);

                for (0..VoxelChunkSize[1]) |y| {
                    const i = x * VoxelChunkSize[1] * VoxelChunkSize[2] + y * VoxelChunkSize[2] + z;
                    self.data[i] = Voxel{
                        .id = if (y > surfaceHeight) 0 // air
                        else if (y == surfaceHeight) 1 // grass
                        else if (y >= surfaceHeight -| 3) 2 // dirt
                        else 3, // stone
                    };
                }
            }
        }
    }

    fn isOpaque(self: VoxelChunk, x: i32, y: i32, z: i32) bool {
        // Treat out-of-bounds as transparent so chunk edges are always drawn
        if (x < 0 or x >= VoxelChunkSize[0] or
            y < 0 or y >= VoxelChunkSize[1] or
            z < 0 or z >= VoxelChunkSize[2]) return false;

        const i = @as(usize, @intCast(x)) * VoxelChunkSize[1] * VoxelChunkSize[2] +
            @as(usize, @intCast(y)) * VoxelChunkSize[2] +
            @as(usize, @intCast(z));
        return self.data[i].id != 0;
    }

    fn isVisible(self: VoxelChunk, x: usize, y: usize, z: usize) bool {
        const xi: i32 = @intCast(x);
        const yi: i32 = @intCast(y);
        const zi: i32 = @intCast(z);
        // Visible if at least one of the 6 faces is exposed (neighbor is air/OOB)
        return !self.isOpaque(xi + 1, yi, zi) or
            !self.isOpaque(xi - 1, yi, zi) or
            !self.isOpaque(xi, yi + 1, zi) or
            !self.isOpaque(xi, yi - 1, zi) or
            !self.isOpaque(xi, yi, zi + 1) or
            !self.isOpaque(xi, yi, zi - 1);
    }

    fn draw(self: VoxelChunk) void {
        for (0..VoxelChunkSize[1]) |y| {
            for (0..VoxelChunkSize[0]) |x| {
                for (0..VoxelChunkSize[2]) |z| {
                    const i = x * VoxelChunkSize[1] * VoxelChunkSize[2] + y * VoxelChunkSize[2] + z;
                    const voxel = self.data[i];

                    if (voxel.id == 0) continue; // skip air
                    if (!self.isVisible(x, y, z)) continue; // skip fully occluded

                    var voxelPosition = rl.Vector3.init(
                        @floatFromInt(x),
                        @floatFromInt(y),
                        @floatFromInt(z),
                    );
                    voxelPosition.x += self.position.x;
                    voxelPosition.y += self.position.y;
                    voxelPosition.z += self.position.z;
                    voxel.draw(voxelPosition);
                }
            }
        }
    }

    fn drawWire(self: VoxelChunk) void {
        for (0..VoxelChunkSize[1]) |y| {
            for (0..VoxelChunkSize[0]) |x| {
                for (0..VoxelChunkSize[2]) |z| {
                    const i = x * VoxelChunkSize[1] * VoxelChunkSize[2] + y * VoxelChunkSize[2] + z;
                    const voxel = self.data[i];

                    if (!self.isVisible(x, y, z)) continue; // skip fully occluded

                    var voxelPosition = rl.Vector3.init(
                        @floatFromInt(x),
                        @floatFromInt(y),
                        @floatFromInt(z),
                    );
                    voxelPosition.x += self.position.x;
                    voxelPosition.y += self.position.y;
                    voxelPosition.z += self.position.z;
                    voxel.drawWire(voxelPosition);
                }
            }
        }
    }
};

pub const VoxelWorld = struct {
    data: []VoxelChunk,

    pub fn init(self: VoxelWorld, allocator: std.mem.Allocator) !void {
        for (0..VoxelWorldSize[0]) |z| {
            for (0..VoxelWorldSize[1]) |x| {
                const i = z * VoxelWorldSize[0] + x;
                self.data[i].data = try allocator.alloc(Voxel, VoxelChunkSize[0] * VoxelChunkSize[1] * VoxelChunkSize[2]);
                self.data[i].position = rl.Vector3.init(
                    @floatFromInt(x * VoxelChunkSize[0]),
                    0,
                    @floatFromInt(z * VoxelChunkSize[2]),
                );
                self.data[i].init();
            }
        }
    }

    pub fn draw(self: VoxelWorld) void {
        for (self.data) |chunk| {
            chunk.draw();
        }
    }

    pub fn drawWire(self: VoxelWorld) void {
        for (self.data) |chunk| {
            chunk.drawWire();
        }
    }
};
