package main

import "core:fmt"
import "core:strings"
import rl "vendor:raylib"

BUTTON_STATE :: enum{
	ACTIVE,
	PRESSED,
}

BUTTON_ID :: enum {
    start_button,
    settings_button,
    settings_to_title_button,
    settings_music_volume_neg,
    settings_music_volume_pos,
}

Button :: struct {
    position: [2]f32,
    size: [2]i32,
    font_size: f32,
    spacing: f32,
    state_changed: bool,
	state: BUTTON_STATE,
    text: cstring,
    text_color: rl.Color, 
    text_color_hover: rl.Color,
    current_color: rl.Color,
}

Button2 :: struct {
    using b: Button,
    current_text: cstring,
    text_clicked: cstring,
}

Ui_Main :: struct {
    // buttons: map[string]Button,
    buttons: [BUTTON_ID]Button,
    start_button: Button,
    settings_button: Button,
    settings_to_title_button: Button,
    settings_music_volume_neg: Button,
    settings_music_volume_pos: Button,
    // settings_music_play_button: Button2,
    font: rl.Font,
}

button_rect :: proc(b: Button) -> rl.Rectangle {
    /* 
    - return the Rectangle associated to that button
    - used for check if mouse has clicked the button
    */
    size := rl.MeasureText(b.text, i32(b.font_size))
    return rl.Rectangle{f32(b.position[0]), f32(b.position[1]), f32(size), f32(b.font_size)}
}

update_button :: proc(b: ^Button) {
// update_button :: proc(b: ^$T) {
    // update mouse state if clicked
    b.current_color = b.text_color
    if rl.CheckCollisionPointRec(rl.GetMousePosition(), button_rect(b^)){
        b.current_color = b.text_color_hover
        if rl.IsMouseButtonPressed(.LEFT) {
            b.state_changed = !b.state_changed
            if b.state == .ACTIVE{
                b.state = .PRESSED
            } else {
                b.state = .ACTIVE
            }
            // fmt.printfln("current state: %v", b.state_changed)
        }
    }
}

draw_button :: proc(b: ^Button, game: Game) {
    rl.DrawTextEx(
        game.ui.font, 
        b.text, 
        rl.Vector2{b.position[0], b.position[1]}, 
        b.font_size, 
        b.spacing,
        b.current_color,
    )
}

draw_title :: proc(game: ^Game){
    rl.BeginDrawing()
    rl.ClearBackground(BLACK)
    game_title_str := strings.clone_to_cstring(fmt.tprint("TINY RACERS"))
    game_title_pos := rl.Vector2{50, 200}
    font_size: f32 = 80
    spacing: f32 = 1
    defer delete(game_title_str)
    rl.DrawTextEx(game.ui.font, game_title_str, game_title_pos, font_size, spacing, rl.RAYWHITE)
    // draw_button(&game.ui.start_button, game^)
    // draw_button(&game.ui.settings_button, game^)
    // draw_button(&game.ui.buttons["start_button"], game^)
    // draw_button(&game.ui.buttons["settings_button"], game^)
    draw_button(&game.ui.buttons[.start_button], game^)
    draw_button(&game.ui.buttons[.settings_button], game^)

    rl.EndDrawing()
}

draw_settings :: proc(game: ^Game) {
    rl.BeginDrawing()
    rl.ClearBackground(BLACK)
    music_volume := strings.clone_to_cstring(fmt.tprint("MUSIC"))
    music_volume_pos := rl.Vector2{100, 200}
    se_volume := strings.clone_to_cstring(fmt.tprint("SE"))
    se_volume_pos := rl.Vector2{100, 250}
    font_size: f32 = 80
    spacing: f32 = 1
    defer delete(music_volume)
    defer delete(se_volume)
    rl.DrawTextEx(game.ui.font, music_volume, music_volume_pos, font_size, spacing, rl.RAYWHITE)
    rl.DrawTextEx(game.ui.font, se_volume, se_volume_pos, font_size, spacing, rl.RAYWHITE)
    draw_button(&game.ui.settings_to_title_button, game^)
    draw_button(&game.ui.settings_music_volume_neg, game^)
    draw_button(&game.ui.settings_music_volume_pos, game^)
    rl.EndDrawing()
}
