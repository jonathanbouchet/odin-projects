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
    car: Car,          // specific entity to that game
    track: Track,      // specific entity to that game
    state: Game_State, // common entity to that game
    ui: Ui_Main,       // common entity to that game
    render_texture: rl.RenderTexture2D, // specific entity to that game,
    shader: rl.Shader, // specific to that game
    debug: bool,       // common flag to that game
}

update_state :: proc(game: ^Game) {
    #partial switch game.state {
        case .TITLE:
            update_button(&game.ui.start_button)
            update_button(&game.ui.settings_button)
            draw_title(game)
            // TO DO: refactoring using switch
            if game.ui.start_button.state == .PRESSED{
				fmt.printfln("story button pressed: %v", game.ui.start_button)
                fmt.printfln("settings button pressed: %v", game.ui.settings_button)
				game.state = .RUN
			} else if game.ui.settings_button.state == .PRESSED{
				fmt.printfln("story button pressed: %v", game.ui.start_button)
                fmt.printfln("settings button pressed: %v", game.ui.settings_button)
				game.state = .SETTINGS
			}
        case .SETTINGS:
            update_button(&game.ui.settings_to_title_button)
            draw_settings(game)
            if game.ui.settings_to_title_button.state == .PRESSED{
				fmt.printfln("story button pressed: %v", game.ui.start_button)
                fmt.printfln("settings button pressed: %v", game.ui.settings_button)
				game.state = .TITLE
                // reset buttons
                // TO DO: refactoring
                game.ui.start_button.state = .ACTIVE
                game.ui.settings_button.state = .ACTIVE
                game.ui.settings_to_title_button.state = .ACTIVE
			}
        case .RUN:
            // UI input
            if rl.IsKeyPressed(.SPACE){
                game.state = .TITLE
                // reset buttons
                // TO DO: refactoring
                game.ui.start_button.state = .ACTIVE
                game.ui.settings_button.state = .ACTIVE
                game.ui.settings_to_title_button.state = .ACTIVE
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
        draw_car(game, true)
    rl.EndTextureMode()

    rl.BeginShaderMode(game.shader)
    rl.DrawTextureRec(
        game.render_texture.texture, 
        rl.Rectangle{0,0, f32(rl.GetScreenWidth()), f32(-1.0 * rl.GetScreenHeight())}, 
        rl.Vector2{0, 0},
        rl.WHITE
    )
    rl.EndShaderMode()
    if game.debug {
        draw_debug(game^)
    }
    rl.EndDrawing()
}