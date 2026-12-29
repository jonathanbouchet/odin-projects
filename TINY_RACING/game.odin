package main

import "core:fmt"
import rl "vendor:raylib"

// define the states of the game
Game_State :: enum {
    TITLE,    // common
    SETTINGS, // common
    RUN,      // common
    WON,      // specific
    LOSE,     // specific
    END,      // common
    RESTART,  // common
}

Game :: struct {
    title: string,
    car: Car,                           // specific entity to that game
    track: Track,                       // specific entity to that game
    state: Game_State,                  // common entity to that game
    ui: Ui_Main,                        // common entity to that game
    render_texture: rl.RenderTexture2D, // specific entity to that game,
    shader: rl.Shader,                  // specific to that game
    debug: bool,                        // common flag to that game
    sound_effect: rl.Music,             // specific to that game
    background_music: rl.Music,         // specific to that game
    background_music_paused: bool,      // specific to that game
    background_music_volume: i32,       // specific to that game
    play_music: bool,                   // common flag to that game
    props: [dynamic]Entity,             // specific to that game
}

update_state :: proc(game: ^Game) {
    #partial switch game.state {
        case .TITLE:
            // update_button(&game.ui.start_button)
            // update_button(&game.ui.settings_button)
            update_button(&game.ui.buttons[.start_button])
            update_button(&game.ui.buttons[.settings_button])
            draw_title(game)
            // if game.ui.start_button.state == .PRESSED{
            if game.ui.buttons[.start_button].state == .PRESSED{
				game.state = .RUN
			// } else if game.ui.settings_button.state == .PRESSED{
            } else if game.ui.buttons[.settings_button].state == .PRESSED{
				game.state = .SETTINGS
			}
            reset_buttons(game)
        case .SETTINGS:
            // starts music for user level
            if game.background_music_paused {
                rl.ResumeMusicStream(game.background_music)
                game.background_music_paused = false
            } else {
                 rl.UpdateMusicStream(game.background_music)
            }
            update_button(&game.ui.settings_to_title_button)
            update_button(&game.ui.settings_music_volume_neg)
            update_button(&game.ui.settings_music_volume_pos)
            if game.ui.settings_music_volume_pos.state == .PRESSED{
                game.background_music_volume += 1
                rl.SetMusicVolume(game.background_music, f32(game.background_music_volume) / 10.0)
                // reset button for keep increasing
                game.ui.settings_music_volume_pos.state = .ACTIVE
            }
            if game.ui.settings_music_volume_neg.state == .PRESSED{
                game.background_music_volume -= 1
                rl.SetMusicVolume(game.background_music, f32(game.background_music_volume)/ 10.0)
                // reset button for keep decreasing
                game.ui.settings_music_volume_neg.state = .ACTIVE
            }
            draw_settings(game)
            if game.ui.settings_to_title_button.state == .PRESSED{
				game.state = .TITLE
                // reset buttons
                reset_buttons(game)
                // stop music
                rl.PauseMusicStream(game.background_music)
                game.background_music_paused = true
			}
        case .RUN:
            // UI input
            if rl.IsKeyPressed(.SPACE){
                game.state = .TITLE
                // reset buttons
                reset_buttons(game)
                // stop music if it was running
                if game.play_music {
                    rl.PauseMusicStream(game.background_music)
                }
                game.background_music_paused = true
            }
            if game.play_music {
                if game.background_music_paused {
                    rl.ResumeMusicStream(game.background_music)
                    game.background_music_paused = false
                } else {
                        rl.UpdateMusicStream(game.background_music)
                }
            }
            update_game(game)
            run_game(game)
        case: // default case
            fmt.printfln("no state")
    }
}

update_game :: proc(game: ^Game) {
    // update
    dt := rl.GetFrameTime()
    update_car(game, dt)
}

run_game :: proc(game: ^Game) {
    rl.BeginDrawing()
    rl.BeginTextureMode(game.render_texture)
        rl.ClearBackground(BLACK)
        draw_track(game.track)
        draw_props(game^)
        draw_car(game, true)
    rl.EndTextureMode()

    rl.BeginShaderMode(game.shader)
    rl.DrawTextureRec(
        game.render_texture.texture, 
        rl.Rectangle{0,0, f32(rl.GetScreenWidth()), f32(-1.0 * rl.GetScreenHeight())}, 
        rl.Vector2{0, 0},
        rl.WHITE,
    )
    rl.EndShaderMode()
    if game.debug {
        draw_debug(game^)
    }
    rl.EndDrawing()
}

reset_buttons :: proc(game: ^Game) {
    // game.ui.start_button.state = .ACTIVE
    // game.ui.settings_button.state = .ACTIVE
    // In Odin, map indexing expressions (m[key]) are not addressable, 
    //so you cannot directly mutate a field of a struct stored inside a map.
    game.ui.buttons[.start_button].state = .ACTIVE
    game.ui.buttons[.settings_button].state = .ACTIVE
    game.ui.settings_to_title_button.state = .ACTIVE
}