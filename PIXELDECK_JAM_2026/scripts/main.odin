package main

import "core:os"
import "core:strings"
import "core:mem"
import "core:fmt"
import "core:math/rand"
import rl "vendor:raylib"
import "core:slice"
import "core:log"

SCREEN_WIDTH  :: 600
SCREEN_HEIGHT :: 600
BACKGROUND_COLOR :: rl.Color{ 20, 20, 20, 255 }
GREEN :: rl.Color{57, 255, 20, 255}

Shape :: struct {
    position: rl.Vector2,
    side: i32,
    color: rl.Color,
    radius: f32,
    rotation: f32,
    rotation_speed: f32,
    is_dragging: bool,
    is_selected: bool,
}

check_pairs :: proc(clicked_colors: [dynamic]rl.Color, iter: i32) -> bool {
    if iter > 1 && clicked_colors[iter - 1] == clicked_colors[iter] {
        return true
    }
    return false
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

    handle, err := os.open("log.txt", {.Create, .Trunc, .Read, .Write })
    assert(err == nil, "Failed to open log file")

    file_logger := log.create_file_logger(handle)
    defer log.destroy_file_logger(file_logger)

    console_logger := log.create_console_logger()
	defer log.destroy_console_logger(console_logger)

    multi_logger := log.create_multi_logger(console_logger, file_logger)
	defer log.destroy_multi_logger(multi_logger)
    context.logger = multi_logger

    log.info("Program started")

    rl.InitWindow(SCREEN_WIDTH, SCREEN_HEIGHT, "Raylib shader")
    defer rl.CloseWindow()
    rl.SetTargetFPS(60)

    // shader := rl.LoadShader("", "bloom.fs")
    shader := rl.LoadShader("", "pixelizer.fs")
    defer rl.UnloadShader(shader)

    max_shapes: i32 : 4
    render_texture := rl.LoadRenderTexture(rl.GetScreenWidth(), rl.GetScreenHeight())

    polys: [max_shapes*2 + 1]Shape
    cols_selected: [max_shapes * 2]rl.Color
    for i in 0..<max_shapes{
        col: rl.Color
        for {
            col = rl.Color{u8(rand.uint32_max(255)),u8(rand.uint32_max(255)),u8(rand.uint32_max(255)), 255}
            if col != BACKGROUND_COLOR {
                break
            }
        }
        // col: = rl.Color{u8(rand.uint32_max(255)),u8(rand.uint32_max(255)),u8(rand.uint32_max(255)), 255}
        polys[i*2] = Shape{
            position=rl.Vector2{rand.float32_range(f32(10), f32(SCREEN_WIDTH-10)), rand.float32_range(f32(10), f32(SCREEN_HEIGHT-10))},
            side=rand.int32_range(3,7),
            color = col,
            radius = rand.float32_range(50, 100),
            rotation_speed = rand.float32_range(-180.0, 180.0),
        }
        polys[2*i + 1] = Shape{
            position=rl.Vector2{rand.float32_range(f32(10), f32(SCREEN_WIDTH-10)), rand.float32_range(f32(10), f32(SCREEN_HEIGHT-10))},
            side=rand.int32_range(3,8),
            color = col,
            radius = rand.float32_range(30, 60),
            rotation_speed = rand.float32_range(-180.0, 180.0),
        }
        cols_selected[i] = col
    }

    // add the single shape/color
    // male sure if does not use an existing color
    selected_color: rl.Color
    for {
        selected_color = rl.Color{u8(rand.uint32_max(255)),u8(rand.uint32_max(255)),u8(rand.uint32_max(255)), 255}
        if !slice.contains(cols_selected[:], selected_color) {
            break
        }
    }
    polys[max_shapes*2] = Shape{
            position=rl.Vector2{rand.float32_range(f32(10), f32(SCREEN_WIDTH-10)), rand.float32_range(f32(10), f32(SCREEN_HEIGHT-10))},
            side=rand.int32_range(3,6),
            color = selected_color,
            radius = rand.float32_range(30, 60),
            rotation_speed = rand.float32_range(-180.0, 180.0),
        }
    

    for poly in polys{
        log.info("x: %v, y: %v", poly.position[0], poly.position[1])
    }

    found: bool
    pair_clicked: [2]rl.Color
    // defer delete(clicked)
    // num_clicked: i32
    res: bool
    
    // Main game loop
    for !rl.WindowShouldClose() {
        // update 
        dt := rl.GetFrameTime()

        // render
        rl.BeginDrawing()
        // rl.ClearBackground({ 20, 20, 20, 255 })
        rl.BeginTextureMode(render_texture)
        rl.ClearBackground({ 20, 20, 20, 255 })

        for &sh in polys {
            if rl.CheckCollisionPointCircle(rl.GetMousePosition(), sh.position, sh.radius) && rl.IsMouseButtonPressed(.LEFT) {
            // if rl.CheckCollisionPointCircle(rl.GetMousePosition(), sh.position, sh.radius) && rl.IsMouseButtonDown(.LEFT) {//&& !sh.is_dragging{
            // use IsMouseButtonDown for drop and drag mechanic
                log.info("collision with %v", sh)
                // sh.is_dragging = true
                sh.is_selected = true
                pair_clicked[0] = sh.color
                // sh.position = rl.GetMousePosition()
                break
                // fmt.printfln("collision with %v", sh)
                // append(&clicked, sh.color)
                // res = check_pairs(clicked, num_clicked)
                // num_clicked += 1

                // sh.position = rl.GetMousePosition()
                // if !slice.contains(cols_selected[:], sh.color) {
                    // found = true
                // }
            }
            // if sh.is_selected {
            //     sh.position = rl.GetMousePosition()
            // }
        }

        for &sh in polys {
            sh.rotation += dt * sh.rotation_speed
            rl.DrawPoly(sh.position, sh.side, sh.radius, sh.rotation, sh.color)
        }

        rl.EndTextureMode()

        rl.BeginShaderMode(shader)
        rl.DrawTextureRec(render_texture.texture, rl.Rectangle{0,0, 600, -600}, rl.Vector2{0, 0},rl.WHITE)
        rl.EndShaderMode()
        rl.DrawFPS(0,0)
        num_shapes_str := strings.clone_to_cstring(fmt.tprintf("# of pairs: %v", len(polys)/2))
        defer delete(num_shapes_str)
        rl.DrawFPS(0, 0)
        rl.DrawText(num_shapes_str, 0, 20, 20, GREEN)
        found_str := strings.clone_to_cstring(fmt.tprintf("clicked unique: %v", found))
        defer delete(found_str)
        rl.DrawText(found_str, 0, 40, 20, GREEN)
        pair_str := strings.clone_to_cstring(fmt.tprintf("found pair: %v", res))
        defer delete(pair_str)
        rl.DrawText(pair_str, 0, 60, 20, GREEN)

        rl.EndDrawing()
    }
}