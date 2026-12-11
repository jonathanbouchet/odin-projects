package main

import rl "vendor:raylib"

WIDTH :: 600
HEIGHT :: 600
BACKGROUND :: rl.Color{20, 20, 20, 255}

main :: proc() {
    rl.SetConfigFlags({.MSAA_4X_HINT, .VSYNC_HINT, .WINDOW_HIGHDPI})
    rl.InitWindow(WIDTH, HEIGHT, "3d texture")
    defer rl.CloseWindow()
    rl.SetTargetFPS(60)

    // camera
    camera := rl.Camera3D{
        position   = { 0.0, 2.0, 5.0 },
        target     = { 0.0, 0.0, 0.0 },
        up         = { 0.0, 1.0, 0.0 },
        fovy       = 60.0,
        projection = .PERSPECTIVE,
    }

    // simple cube
    cube_mesh := rl.GenMeshCube(1.0, 1.0, 1.0)
    cube_model := rl.LoadModelFromMesh(cube_mesh)
    defer rl.UnloadModel(cube_model)

    // cube with texture
    cube_mesh_2 := rl.GenMeshCube(1.0, 1.0, 1.0)
    cube_model_2 := rl.LoadModelFromMesh(cube_mesh_2)
    defer rl.UnloadModel(cube_model_2)
    texture := rl.LoadTexture("cubicmap_atlas.png")
    defer rl.UnloadTexture(texture)
    cube_model_2.materials[0].maps[rl.MaterialMapIndex.ALBEDO].texture = texture

    // glb model
    godette := rl.LoadModel("godette.glb")

    // load shader
    shader := rl.LoadShader("", "pixelizer.fs")
    defer rl.UnloadShader(shader)

    render_w := f32(WIDTH)
    render_h := f32(HEIGHT)
    pixel_w  : f32 = 4.0
    pixel_h  : f32 = 4.0

    rl.SetShaderValue(shader, rl.GetShaderLocation(shader, "renderWidth"),  &render_w, .FLOAT)
    rl.SetShaderValue(shader, rl.GetShaderLocation(shader, "renderHeight"), &render_h, .FLOAT)
    rl.SetShaderValue(shader, rl.GetShaderLocation(shader, "pixelWidth"),   &pixel_w,  .FLOAT)
    rl.SetShaderValue(shader, rl.GetShaderLocation(shader, "pixelHeight"),  &pixel_h,  .FLOAT)

    // RenderTexture holds the 3D pass before pixelation
    target := rl.LoadRenderTexture(WIDTH, HEIGHT)
    defer rl.UnloadRenderTexture(target)

    rotation: f32 = 0

    for !rl.WindowShouldClose() {
        // update
        dt := rl.GetFrameTime()
        rotation += 1

        // first pass: draw offscreen render texture
        rl.BeginTextureMode(target)
            rl.ClearBackground(BACKGROUND)
            rl.BeginMode3D(camera)
            rl.DrawModelEx(cube_model, {-2.0, 0.0, 0.0}, {0.0, 1.0, 0.0}, rotation, 1.0, rl.RED)
            rl.DrawModelEx(cube_model_2, {0.0, 0.0, 0.0}, {0.0, 1.0, 0.0}, rotation, 1.0, rl.RAYWHITE)
            rl.DrawModelEx(godette, {2.0, 0.0, 0.0}, rl.Vector3{0.0, 1.0, 0.0}, rotation, rl.Vector3{ 1.0, 1.0, 1.0 }, rl.RAYWHITE)
            rl.EndMode3D()
        rl.EndTextureMode()

        // second pass: Draw RenderTexture to screen with pixelizer shader
        rl.ClearBackground(rl.BLACK)
            rl.BeginShaderMode(shader)
            // Negative height flips the OpenGL framebuffer vertically
            src_rect := rl.Rectangle{0, 0, f32(target.texture.width), -f32(target.texture.height)}
            rl.DrawTextureRec(target.texture, src_rect, {0, 0}, rl.WHITE)
        rl.EndShaderMode()

        // Draw the grid afterward, without the pixelizer shader
        rl.BeginMode3D(camera)
        rl.DrawGrid(10, 1.0)
        rl.EndMode3D()

        // rl.BeginDrawing()
        // rl.ClearBackground(BACKGROUND)
        // rl.BeginMode3D(camera)
        // rl.DrawModelEx(cube_model, {-2.0, 0.0, 0.0}, {0.0, 1.0, 0.0}, rotation, 1.0, rl.RED)
        // rl.DrawModelEx(cube_model_2, {2.0, 0.0, 0.0}, {0.0, 1.0, 0.0}, rotation, 1.0, rl.RAYWHITE)
        // rl.DrawGrid(10, 1.0)
        // rl.EndMode3D()

        rl.DrawFPS(0, 0)
        rl.EndDrawing()
    }
}
