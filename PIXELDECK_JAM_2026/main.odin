package main

import "core:mem"
import "core:fmt"
import rl "vendor:raylib"

FULL_SCREEN_WIDTH :: 800
WIDTH_UI :: 200
SCREEN_WIDTH :: 600
SCREEN_HEIGHT :: 600
OUTLINE_UI :: 4
BACKGROUND_GAME :: rl.Color{ 10, 10, 10, 255 }
BACKGROUND_UI :: rl.Color{46, 34, 47, 255}
GREEN :: rl.Color{57, 255, 20, 255}
MIN_SIZE :: 15
MAX_SIZE :: 25
INITIAL_TIME :: 10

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
    rl.InitAudioDevice()

    game := init_game()
    fmt.printfln("game: %v", game)

    for poly in game.polys{
        fmt.printfln("x: %v, y: %v", poly.position[0], poly.position[1])
    }

    start_button := Button{
        position = [2]f32{350.0, 400.0}, 
        text = "START",
        font_size = 40.0,
        spacing = 2.0,
        text_color = rl.RAYWHITE,
        text_color_hover = GREEN,
        state = .ACTIVE,
    }

    continue_button := Button{
        position = [2]f32{320.0, 450.0}, 
        text = "CONTINUE",
        font_size = 40.0,
        spacing = 2.0,
        text_color = rl.RAYWHITE,
        text_color_hover = GREEN,
        state = .ACTIVE,
    }

    restart_button := Button{
        position = [2]f32{320.0, 450.0}, 
        text = "RESTART",
        font_size = 40.0,
        spacing = 2.0,
        text_color = rl.RAYWHITE,
        text_color_hover = GREEN,
        state = .ACTIVE,
    }

    // Main game loop
    for !rl.WindowShouldClose() {
        // update 
        update_button(&start_button)
        update_button(&continue_button)
        update_button(&restart_button)
        update_game(&game)

        // render game
        if game.state != .WIN && game.just_won {
            rl.PauseMusicStream(game.background_music)
            rl.PlayMusicStream(game.win_music)
            rl.SetMusicVolume(game.win_music, 0.5)
            game.state = .WIN
        } else if game.state != .END && game.just_lost {
            rl.StopMusicStream(game.background_music)
            rl.PlayMusicStream(game.lost_music)
            rl.SetMusicVolume(game.lost_music, 0.5)
            game.state = .END
        }
        else {
        }

        if game.state == .END {
            fmt.printfln("in game.state == .END")
            rl.UpdateMusicStream(game.lost_music)
            fmt.printfln("restart button: %v", restart_button)
            draw_lost(restart_button, game)
            if restart_button.state == .PRESSED {
                game.score.count_current_pairs = 0
                game.score.count_errors = 0
                game.max_shapes = 2 // default values
                game.wave = 1 // default values
                game.max_time_per_wave = INITIAL_TIME // default vlaues
                game.wave_start_time = INITIAL_TIME // default values

                // delete the last pixel to be found from the previous wave
                clear(&game.polys)

                //reset the continue button state
                restart_button.state = .ACTIVE
                continue_button.state = .ACTIVE
                generate_polygons(&game)
                game.state = .RUN
                game.just_lost = false
                rl.StopMusicStream(game.lost_music)
                rl.PlayMusicStream(game.background_music) // Start it again after StopMusicStream
            }
        } else if game.state == .WIN {
            rl.UpdateMusicStream(game.win_music)
            fmt.printfln("contine button: %v", continue_button)
            draw_win(continue_button, game)
            if continue_button.state == .PRESSED {
                game.score.count_current_pairs = 0
                game.score.count_errors = 0
                game.max_shapes += 2
                game.wave += 1
                game.wave_start_time = game.max_time_per_wave + f32(2*game.wave)

                // delete the last pixel to be found from the previous wave
                clear(&game.polys)

                //reset the continue button state
                continue_button.state = .ACTIVE
                restart_button.state = .ACTIVE
                generate_polygons(&game)
                game.state = .RUN
                game.just_won = false
                rl.StopMusicStream(game.win_music)
                rl.ResumeMusicStream(game.background_music)
            }
        } else if game.state == .INIT {
            if start_button.state == .PRESSED{
                //start game
                game.wave_start_time -= rl.GetFrameTime()
                game.state = .RUN
                rl.PlayMusicStream(game.background_music)
                rl.SetMusicVolume(game.background_music, 0.5)
                draw_game(game)
                draw_ui(game)
            } else {
                rl.UpdateMusicStream(game.background_music)
                draw_init(game)
                draw_button(start_button, game)
            }
        } else if game.state == .RUN {
            // game is running by default
            rl.UpdateMusicStream(game.background_music)
            game.wave_start_time -= rl.GetFrameTime()
            draw_game(game)
            draw_ui(game)
        }
        else {
            // game is running by default
            rl.UpdateMusicStream(game.background_music)
            game.state = .RUN // not sure
            game.wave_start_time -= rl.GetFrameTime()
            draw_game(game)
            draw_ui(game)
        }
    }
    defer_delete_game(&game)
}