package flappy_bird

import "core:mem"
import "core:fmt"
import "core:strings"
import rl "vendor:raylib"

WIDTH :: 288
HEIGHT :: 512
FPS :: 60
BLACK :: rl.Color{20, 20, 20, 255}
GREEN :: rl.Color{57, 255, 20, 255}
BLUE :: rl.Color{0, 0, 28, 255}
GRAVITY :: 500

Player :: struct {
    position: rl.Vector2,
    velocity: rl.Vector2,
    dimension: rl.Vector2,
    color: rl.Color,
}

update_player :: proc(player: ^Player) {
    dt := rl.GetFrameTime()

    // Euler integration
    player.velocity.x = 0

    if rl.IsKeyPressed(.SPACE) {
        fmt.printfln("pressed")
        player.velocity.y = -300
    }

    player.velocity.y += GRAVITY * dt

    player.position.x += player.velocity.x * dt
    player.position.y += player.velocity.y * dt
}

draw_debug :: proc() {
    /*
    various "debug" utils:
    - draw the FPS number
    - draw lines, h and v, representing the mid-screen
    */
    fps_str := strings.clone_to_cstring(fmt.tprintf("FPS: %v", rl.GetFPS()))
    defer delete(fps_str)
	rl.DrawText(fps_str, 0, 0, 10, GREEN)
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
    rl.InitWindow(WIDTH, HEIGHT, "flappy bird")
    rl.SetTargetFPS(FPS)

    player := Player {
        position = {WIDTH/2, HEIGHT/4},
        dimension = {30, 30},
        color = BLUE,
    }

    for !rl.WindowShouldClose() {
        // update
        update_player(&player)
        rl.BeginDrawing()
        rl.ClearBackground(BLACK)
        rl.DrawRectangleV(player.position, player.dimension, player.color)
        draw_debug()
        rl.EndDrawing()
    }
    rl.CloseWindow()
}