package main

import "core:mem"
import "core:fmt"
import rl "vendor:raylib"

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

    rl.InitWindow(FULL_SCREEN_WIDTH, SCREEN_HEIGHT, "Raylib shader")
    defer rl.CloseWindow()
    rl.SetTargetFPS(60)

    game := init_game()

    for poly in game.polys{
        fmt.printfln("x: %v, y: %v", poly.position[0], poly.position[1])
    }

    // Main game loop
    for !rl.WindowShouldClose() {
        // update 
        dt := rl.GetFrameTime()
        update_game(&game)

        // render game
        draw_game(game)

        // rendeer ui
        draw_ui(game)

    }
    defer_delete_game(&game)
}