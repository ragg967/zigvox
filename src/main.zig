const rl = @import("raylib");
const std = @import("std");
const world = @import("world.zig");
//teeee :3

pub fn main() anyerror!void {
    // Initialization
    //--------------------------------------------------------------------------------------
    var arena: std.heap.ArenaAllocator = .init(std.heap.smp_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const screenWidth = 800;
    const screenHeight = 450;

    rl.initWindow(screenWidth, screenHeight, "ZigVox");
    defer rl.closeWindow(); // Close window and OpenGL context

    rl.toggleFullscreen();
    rl.disableCursor(); // Limit cursor to relative movement inside the window

    // set up the camera
    var camera = rl.Camera{
        .position = .init(world.VoxelChunkSize[0] + 16, world.VoxelChunkSize[1] + 16, world.VoxelChunkSize[2] + 16),
        .target = .init(0, 0, 0),
        .up = .init(0, 1, 0),
        .fovy = 45,
        .projection = .perspective,
    };

    var map = world.VoxelWorld{
        .data = try allocator.alloc(world.VoxelChunk, world.VoxelWorldSize[0] * world.VoxelWorldSize[1]),
    };
    try map.init(allocator);

    var debug: bool = false;

    const model: rl.Model = try rl.loadModelFromMesh(try initMesh(allocator));
    //--------------------------------------------------------------------------------

    // Main game loop
    while (!rl.windowShouldClose()) { // Detect window close button or ESC key
        // Update
        //-----------------------------------------------------------------------------
        camera.update(.free);

        if (rl.isKeyPressed(.z)) {
            camera.target = .init(0, 0, 0);
        }
        if (rl.isKeyPressed(.g)) {
            if (debug) debug = false else debug = true;
        }

        //-----------------------------------------------------------------------------

        // Draw
        //-----------------------------------------------------------------------------
        rl.beginDrawing();
        defer rl.endDrawing();

        rl.clearBackground(.ray_white);

        {
            camera.begin();
            defer camera.end();

            rl.drawModel(model, rl.Vector3.init(0, 0, 0), 1, .orange);

            //if (!debug) map.draw() else map.drawWire();

            if (debug) rl.drawGrid((world.VoxelWorldSize[0] * world.VoxelChunkSize[0] * 2), 1);
        }
        rl.drawFPS(0, 0);
        //-----------------------------------------------------------------------------
    }
}

fn initMesh(allocator: std.mem.Allocator) !rl.Mesh {
    var mesh: rl.Mesh = std.mem.zeroes(rl.Mesh);
    mesh.triangleCount = 2;
    mesh.vertexCount = mesh.triangleCount * 3;

    const tri_count = @as(usize, @intCast(mesh.triangleCount));
    const vert_count = @as(usize, @intCast(mesh.vertexCount));

    // alloc(f32, n) allocates n floats — no need to multiply by @sizeOf(f32)
    mesh.vertices = (try allocator.alloc(f32, vert_count * 3)).ptr;
    mesh.texcoords = (try allocator.alloc(f32, vert_count * 2)).ptr;
    mesh.normals = (try allocator.alloc(f32, vert_count * 3)).ptr;

    _ = tri_count; // remove if unused elsewhere

    // vertex 0
    mesh.vertices[0] = 0;
    mesh.vertices[1] = 0;
    mesh.vertices[2] = 0;
    mesh.normals[0] = 0;
    mesh.normals[1] = 1;
    mesh.normals[2] = 0;
    mesh.texcoords[0] = 0;
    mesh.texcoords[1] = 0;

    // vertex 1
    mesh.vertices[3] = 1;
    mesh.vertices[4] = 0;
    mesh.vertices[5] = 2;
    mesh.normals[3] = 0;
    mesh.normals[4] = 1;
    mesh.normals[5] = 0;
    mesh.texcoords[2] = 0.5;
    mesh.texcoords[3] = 1.0;

    // vertex 2
    mesh.vertices[6] = 2;
    mesh.vertices[7] = 0;
    mesh.vertices[8] = 0;
    mesh.normals[6] = 0;
    mesh.normals[7] = 1;
    mesh.normals[8] = 0;
    mesh.texcoords[4] = 1.0;
    mesh.texcoords[5] = 0.0;

    rl.uploadMesh(&mesh, false);
    return mesh;
}
