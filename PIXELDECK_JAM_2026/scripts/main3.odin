package main

import "core:os"
import "core:strings"
import "core:mem"
import "core:fmt"
import "core:math/rand"
import rl "vendor:raylib"
import "core:slice"
import "core:log"

FULL_SCREEN_WIDTH :: 800
WIDTH_UI :: 200
SCREEN_WIDTH :: 600
SCREEN_HEIGHT :: 600
OUTLINE_UI :: 4
BACKGROUND_GAME :: rl.Color{ 20, 20, 20, 255 }
BACKGROUND_UI :: rl.Color{46, 34, 47, 255}
GREEN :: rl.Color{57, 255, 20, 255}
MIN_SIZE :: 10
MAX_SIZE :: 14

Score :: struct {
    score: i32,
    count_current_pairs: i32,
    count_errors: i32,
}

Shape :: struct {
    id: i32,
    position: rl.Vector2,
    side: i32,
    color: rl.Color,
    radius: f32,
    rotation: f32,
    rotation_speed: f32,
    is_selected: bool,
}

check_pairs :: proc(clicked_colors: [2]Shape) -> bool {
    if clicked_colors[0].color == clicked_colors[1].color {
        return true
    }
    return false
}

find_index_by_id :: proc(polys: []Shape, id: i32) -> (int, bool) {
    for i in 0..<len(polys) {
        if polys[i].id == id {
            return i, true
        }
    }
    return 0, false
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

    rl.InitWindow(FULL_SCREEN_WIDTH, SCREEN_HEIGHT, "Raylib shader")
    defer rl.CloseWindow()
    rl.SetTargetFPS(60)

    // shader := rl.LoadShader("", "pixelizer.fs")
    shader := rl.LoadShader("", "bloom.fs")
    defer rl.UnloadShader(shader)

    max_shapes: i32 : 10
    render_texture := rl.LoadRenderTexture(SCREEN_WIDTH, SCREEN_HEIGHT)
    defer rl.UnloadTexture(render_texture.texture)

    polys: [dynamic]Shape
    defer delete(polys)
    cols_selected: [max_shapes * 2]rl.Color

    gap:f32 = 2.0 // desired clearance in pixels
    max_attempts := 500

    for i in 0..<max_shapes {
        col: rl.Color
        for {
            col = rl.Color{u8(rand.uint32_max(255)),u8(rand.uint32_max(255)),u8(rand.uint32_max(255)), 255}
            if col != BACKGROUND_GAME {
                break
            }
        }

        for shape_index in 0..<2 {
            side := i32(4)//rand.int32_range(3, 7)
            if shape_index == 1 {
                side = i32(4)//rand.int32_range(3, 8)
            }
            radius := rand.float32_range(MIN_SIZE, MAX_SIZE)

            placed := false
            position: rl.Vector2

            for attempt in 0..<max_attempts {
                // Keep the whole bounding circle on screen.
                position = rl.Vector2{
                    rand.float32_range(radius, f32(SCREEN_WIDTH) - radius),
                    rand.float32_range(radius, f32(SCREEN_HEIGHT) - radius),
                }

                overlaps := false
                for existing in polys {
                    dx := position.x - existing.position.x
                    dy := position.y - existing.position.y
                    min_distance := radius + existing.radius + gap

                    if dx*dx + dy*dy < min_distance*min_distance {
                        overlaps = true
                        break
                    }
                }

                if !overlaps {
                    placed = true
                    break
                }
            }

            if !placed {
                // The screen may be too crowded to fit another shape.
                // Skip it, reduce the radius, or retry with a smaller gap.
                continue
            }

            append(&polys, Shape{
                id = i*2 + i32(shape_index),
                position = position,
                side = side,
                color = col,
                radius = radius,
                rotation_speed = rand.float32_range(-180.0, 180.0),
            })
        }

        cols_selected[i] = col
    }

    // add the single shape/color
    // make sure if does not use an existing color
    selected_color: rl.Color
    for {
        selected_color = rl.Color{u8(rand.uint32_max(255)),u8(rand.uint32_max(255)),u8(rand.uint32_max(255)), 255}
        if !slice.contains(cols_selected[:], selected_color) {
            break
        }
    }
    append(&polys,Shape{
        id = max_shapes*2,
        position=rl.Vector2{rand.float32_range(f32(10), f32(SCREEN_WIDTH-10)), rand.float32_range(f32(10), f32(SCREEN_HEIGHT-10))},
        side=i32(4),//rand.int32_range(3,6),
        color = selected_color,
        radius = rand.float32_range(MIN_SIZE, MAX_SIZE),
        rotation_speed = rand.float32_range(-10.0, 10.0),
    })
    
    for poly in polys{
        log.infof("x: %v, y: %v", poly.position[0], poly.position[1])
    }

    score:= Score{count_current_pairs = 0}
    pair_clicked: [2]Shape
    num_clicked: i32
    res: bool

    font := rl.LoadFontEx("ARCADECLASSIC.TTF", 64, nil, 0)
    
    // Main game loop
    for !rl.WindowShouldClose() {
        // update 
        dt := rl.GetFrameTime()

        // render
        rl.BeginTextureMode(render_texture)
        rl.ClearBackground(BACKGROUND_GAME)

        for &sh in polys {
            if rl.CheckCollisionPointCircle(rl.GetMousePosition(), sh.position, sh.radius) && rl.IsMouseButtonPressed(.LEFT) {
                if num_clicked == 1{
                    log.infof("second pair collision with %v", sh)
                    sh.is_selected = true
                    pair_clicked[1] = sh
                    num_clicked += 1
                    break
                } else {
                    log.infof("first pair: collision with %v", sh)
                    sh.is_selected = true
                    pair_clicked[0] = sh
                    num_clicked += 1
                    break
                }
         
            }
        }

        if num_clicked == 2 {
            res = check_pairs(pair_clicked)
            log.info("start eval")
            if res {
                // found a pair
                log.info("found")
                // Look up both before removing either.
                i, found_i := find_index_by_id(polys[:], pair_clicked[0].id)
                j, found_j := find_index_by_id(polys[:], pair_clicked[1].id)

                if found_i && found_j && i != j {
                    if i < j {
                        i, j = j, i
                    }
                    ordered_remove(&polys, i)
                    ordered_remove(&polys, j)
                }
            } else {
                score.count_errors += 1
            }
            num_clicked = 0
            score.count_current_pairs = max_shapes - i32(len(polys)/2)
        }

        if score.count_current_pairs == max_shapes{
            score.score += 1
        }

        for &sh in polys {
            sh.rotation += dt * sh.rotation_speed
            rl.DrawPoly(sh.position, sh.side, sh.radius, sh.rotation, sh.color)
        }

        rl.EndTextureMode()

        // Draw the window: clear it, then draw the game through the shader.
        rl.BeginDrawing()
        rl.ClearBackground(BACKGROUND_UI)

        rl.BeginShaderMode(shader)
        rl.DrawTextureRec(
            render_texture.texture,
            rl.Rectangle{0, 0, f32(SCREEN_WIDTH), -f32(SCREEN_HEIGHT)},
            rl.Vector2{0, 0},
            rl.WHITE,
        )
        rl.EndShaderMode()

        rl.DrawFPS(0,0)
        {
            num_shapes_str := strings.clone_to_cstring(fmt.tprintf("PAIRS %v", score.count_current_pairs))
            defer delete(num_shapes_str)
            num_errors_str := strings.clone_to_cstring(fmt.tprintf("ERRORS %v", score.count_errors))
            defer delete(num_errors_str)
            rl.DrawText(num_shapes_str, 0, 20, 20, GREEN)
            pair_str := strings.clone_to_cstring(fmt.tprintf("found pair: %v", res))
            defer delete(pair_str)
            rl.DrawText(pair_str, 0, 40, 20, GREEN)
            score_str := strings.clone_to_cstring(fmt.tprintf("SCORE %v", score.score))
            defer delete(score_str)
            rl.DrawText(score_str, 0, 60, 20, GREEN)
            num_clicked_str := strings.clone_to_cstring(fmt.tprintf("NUM CLICKED: %v", num_clicked))
            defer delete(num_clicked_str)
            rl.DrawText(num_clicked_str, 0, 80, 20, GREEN)

            // draw UI after ending the shader mode, so it stays unpixelated.
            rl.DrawRectangle(
                SCREEN_WIDTH, 0,
                WIDTH_UI, SCREEN_HEIGHT,
                BACKGROUND_UI,
            )
            rl.DrawRectangleLinesEx(
                rl.Rectangle{f32(SCREEN_WIDTH), 0, f32(WIDTH_UI), SCREEN_HEIGHT}, 
                OUTLINE_UI, 
                rl.RAYWHITE)
            score_pos := rl.Vector2{610, 20}
            pair_pos := rl.Vector2{610, 80}
            error_pos := rl.Vector2{610, 140}
            font_size: f32 = 36
            spacing: f32 = 2
            rl.DrawTextEx(font, score_str, score_pos, font_size, spacing, rl.RAYWHITE)
            rl.DrawTextEx(font, num_shapes_str, pair_pos, font_size, spacing, rl.RAYWHITE)
            rl.DrawTextEx(font, num_errors_str, error_pos, font_size, spacing, rl.RAYWHITE)
        }

        rl.EndDrawing()
    }
}