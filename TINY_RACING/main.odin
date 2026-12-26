package main

import "core:mem"
import "core:fmt"
import "core:strings"
import rl "vendor:raylib"
import rlgl "vendor:raylib/rlgl"

WIDTH :: 600
HEIGHT :: 600
FPS :: 60
BLACK :: rl.Color{20, 20, 20, 255}
BLUE :: rl.Color{0, 0, 28, 255}
BACKGROUND :: rl.Color{33, 191, 143, 255}
GREEN :: rl.Color{57, 255, 20, 255}
POINT_COUNT :: 50
ROAD_HALF_WIDTH :: 32 // -> 64px/2

draw_debug :: proc() {
    /*
    various "debug" utils:
    - draw the FPS number
    - draw lines, h and v, representing the mid-screen
    */
	fps_str := strings.clone_to_cstring(fmt.tprintf("FPS: %v", rl.GetFPS()))
    defer delete(fps_str)
	rl.DrawText(fps_str, 0, 0, 20, GREEN)
    rl.DrawLineV(rl.Vector2{0, HEIGHT/2}, {WIDTH, HEIGHT/2}, GREEN)
    rl.DrawLineV(rl.Vector2{WIDTH/2, 0}, {WIDTH/2, HEIGHT}, GREEN)
}

main :: proc() {
    // entry point
    tracking: mem.Tracking_Allocator
    mem.tracking_allocator_init(&tracking, context.allocator)
    context.allocator = mem.tracking_allocator(&tracking)

    defer {
        fmt.println("Memory statistics:")
        fmt.printfln("  Current:   %d bytes", tracking.current_memory_allocated)
        fmt.printfln("  Peak:      %d bytes", tracking.peak_memory_allocated)
        fmt.printfln("  Allocated: %d bytes total", tracking.total_memory_allocated)
        fmt.printfln("  Freed:     %d bytes total", tracking.total_memory_freed)
        fmt.printfln("  Allocations: %d", tracking.total_allocation_count)
        fmt.printfln("  Frees:       %d", tracking.total_free_count)

        if len(tracking.allocation_map) > 0 {
            fmt.eprintf("\nUnfreed allocations: %d\n", len(tracking.allocation_map))

            for _, entry in tracking.allocation_map {
                fmt.eprintf(
                    "  %d bytes allocated at %v\n",
                    entry.size,
                    entry.location,
                )
            }
        }

        if len(tracking.bad_free_array) > 0 {
            fmt.eprintf(
                "\nIncorrect frees: %d\n",
                len(tracking.bad_free_array),
            )

            for entry in tracking.bad_free_array {
                fmt.eprintf(
                    "  %p freed at %v\n",
                    entry.memory,
                    entry.location,
                )
            }
        }

        mem.tracking_allocator_destroy(&tracking)
    }

    rl.SetConfigFlags({.MSAA_4X_HINT, .VSYNC_HINT, .WINDOW_HIGHDPI})
    rl.InitWindow(WIDTH, HEIGHT, "tiny car")
    rl.SetTargetFPS(FPS)

    shader := rl.LoadShader("", "pixelizer.fs")
    defer rl.UnloadShader(shader)
    target1 := rl.LoadRenderTexture(rl.GetScreenWidth(), rl.GetScreenHeight())

    texture := rl.LoadTexture("road_tile_64x64.png")
    track: Track = generate_track()
    track.textureId = texture.id

    model: Sprite_Model = {
        texture = rl.LoadTexture("YellowCar.png"),
        num_frames = 8,
        current_frame = 0,
        frame_width = 16,
        frame_height = 16,
        rotation = 45.0,
        rotation_speed = 45,
        spread = 2.0,
        scale = 2.0,
        reversed = true,
        orientation = .HORIZONTAL,
    }

    car := Car{
        pos           = {160, 90},
        vel           = {0, 0},
        angle         = 0,//math.PI,
        accel         = 350.0, // Reaches max speed in ~0.8 seconds
        reverse_accel = 200.0, // Slower acceleration in reverse
        max_speed     = 280.0, // Fast enough to cross a 320px screen in ~1.1s
        turn_speed    = 2.2,   // Radians/sec (~240 degrees/sec)
        grip          = 0.18,  // Snappy cornering with slight natural slip
        drag          = 0.02,  // Gentle coasting deceleration when off the gas
        model = model,
    }

    for !rl.WindowShouldClose() {
        // update
        dt := rl.GetFrameTime()
        update_car(&car, dt)

        rl.BeginDrawing()
        rl.BeginTextureMode(target1)

            rl.ClearBackground(BLACK)
            draw_track(track)

            draw_car(car, true)
        rl.EndTextureMode()

        rl.BeginShaderMode(shader)
        rl.DrawTextureRec(target1.texture, rl.Rectangle{0,0, 600, -600}, rl.Vector2{0, 0},rl.WHITE)
        rl.EndShaderMode()
        // for i in 0..<POINT_COUNT {
        //     next := (i + 1) % POINT_COUNT

        //     rlgl.SetTexture(texture.id)
        //     rlgl.Begin(rlgl.QUADS)
        //     rlgl.Color4ub(255, 255, 255, 255)
        //     // UVs mapping
        //     rlgl.TexCoord2f(0.0, 0.0); rlgl.Vertex2f(track.left[i].x, track.left[i].y)
        //     rlgl.TexCoord2f(0.0, 1.0); rlgl.Vertex2f(track.left[next].x, track.left[next].y)
        //     rlgl.TexCoord2f(1.0, 1.0); rlgl.Vertex2f(track.right[next].x, track.right[next].y)
        //     rlgl.TexCoord2f(1.0, 0.0); rlgl.Vertex2f(track.right[i].x, track.right[i].y)

        //     rlgl.End()
        //     rlgl.SetTexture(0)
        // }
        // draw_car(car, true)

        draw_debug()
        rl.EndDrawing()
    }
    rl.CloseWindow()
}