package two_shaders

import "core:mem"
import "core:fmt"
import rl "vendor:raylib"
import "core:math/rand"

SCREEN_WIDTH  :: 600
SCREEN_HEIGHT :: 600

Shape :: struct {
    position: rl.Vector2,
    side: i32,
    color: rl.Color,
    radius: f32,
    rotation: f32,
    rotation_speed: f32,
}

main :: proc() {
    // Track allocations made through context.allocator.
    tracking: mem.Tracking_Allocator
    mem.tracking_allocator_init(&tracking, context.allocator)

    // Any allocation using context.allocator is now tracked.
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

    rl.InitWindow(SCREEN_WIDTH, SCREEN_HEIGHT, "Raylib shader")
    defer rl.CloseWindow()
    rl.SetTargetFPS(60)

    bloom_shader := rl.LoadShader("", "bloom.fs")
    pixel_shader := rl.LoadShader("", "pixelizer.fs")
    defer rl.UnloadShader(bloom_shader)
    defer rl.UnloadShader(pixel_shader)

    target1 := rl.LoadRenderTexture(rl.GetScreenWidth(), rl.GetScreenHeight())
    target2 := rl.LoadRenderTexture(rl.GetScreenWidth(), rl.GetScreenHeight())

    polys: [dynamic]Shape
    defer delete(polys)
    s := Shape{
            position=rl.Vector2{rand.float32_range(f32(10), f32(SCREEN_WIDTH-10)), rand.float32_range(f32(10), f32(SCREEN_HEIGHT-10))},
            side=rand.int32_range(3, 6),
            color = rl.Color{u8(rand.uint32_max(255)),u8(rand.uint32_max(255)),u8(rand.uint32_max(255)), 255},
            radius = rand.float32_range(50, 100),
            rotation_speed = rand.float32_range(-180.0, 180.0),
    }
    append(&polys, s)

    // Main game loop
    for !rl.WindowShouldClose() {
        // update 
        dt := rl.GetFrameTime()

        for &sh in polys {
            sh.rotation += dt * sh.rotation_speed
            rl.DrawPoly(sh.position, sh.side, sh.radius, sh.rotation, sh.color)
        }

        // draw normal scene, no shaders
        rl.BeginTextureMode(target1)
            rl.ClearBackground(rl.BLACK)

            rl.DrawCircle(300, 300, 100, rl.RED)
            rl.DrawRectanglePro(rl.Rectangle{100, 100, 50, 50}, rl.Vector2{0, 0}, 45,rl.YELLOW)
            rl.DrawRectangleRec({200, 150, 100, 100}, rl.BLUE)

            for &sh in polys {
            sh.rotation += dt * sh.rotation_speed
            rl.DrawPoly(sh.position, sh.side, sh.radius, sh.rotation, sh.color)
        }

        rl.EndTextureMode()

        // pass 1: Pixelize target1 -> target2
        rl.BeginTextureMode(target2)
            rl.ClearBackground(rl.BLANK)
            rl.BeginShaderMode(bloom_shader)
                rec1 := rl.Rectangle{0, 0, f32(target1.texture.width), -f32(target1.texture.height)}
                rl.DrawTextureRec(target1.texture, rec1, {0, 0}, rl.WHITE)
            rl.EndShaderMode()
        rl.EndTextureMode()

        // pass 2: Bloom target2 -> Screen
        rl.BeginDrawing()
            rl.ClearBackground(rl.BLACK)
            rl.BeginShaderMode(pixel_shader)
                rec2 := rl.Rectangle{0, 0, f32(target2.texture.width), -f32(target2.texture.height)}
                rl.DrawTextureRec(target2.texture, rec2, {0, 0}, rl.WHITE)
            rl.EndShaderMode()
        rl.EndDrawing()

        // render
        // rl.BeginDrawing()
        // rl.BeginTextureMode(render_texture)
        //     rl.ClearBackground({ 20, 20, 20, 255 })
        //     rl.DrawRectanglePro(rl.Rectangle{100, 100, 50, 50}, rl.Vector2{0, 0}, 45,rl.YELLOW)
        //     rl.DrawRectangleRec({200, 150, 100, 100}, rl.BLUE)
        //     rl.DrawRectangleRec({400, 350, 5, 10}, rl.PINK)
        //     rl.DrawPoly({400, 400}, 5, 50, 0, rl.GREEN)
        // rl.EndTextureMode()

        // rl.BeginShaderMode(shader)
        // rl.DrawTextureRec(render_texture.texture, rl.Rectangle{0,0, 600, -600}, rl.Vector2{0, 0},rl.WHITE)
        // rl.EndShaderMode()

        // rl.EndDrawing()
    }
}