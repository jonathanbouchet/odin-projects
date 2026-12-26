package main

import "core:fmt"
import "core:strings"
import rl "vendor:raylib"

BUTTON_STATE :: enum{
	ACTIVE,
	PRESSED,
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

Ui_Main :: struct {
    buttons: [dynamic]Button,
    start_button: Button,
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

draw_button :: proc(game: ^Game) {
    rl.DrawTextEx(
        game.ui.font, 
        game.ui.start_button.text, 
        rl.Vector2{game.ui.start_button.position[0], game.ui.start_button.position[1]}, 
        game.ui.start_button.font_size, 
        game.ui.start_button.spacing,
        game.ui.start_button.current_color,
    )
}

draw_title :: proc(game: ^Game){
    rl.BeginDrawing()
    rl.ClearBackground(BLACK)
    game_title_str := strings.clone_to_cstring(fmt.tprint("TINY RACERS"))
    game_title_pos := rl.Vector2{100, 200}
    font_size: f32 = 80
    spacing: f32 = 1
    defer delete(game_title_str)
    rl.DrawTextEx(game.ui.font, game_title_str, game_title_pos, font_size, spacing, rl.RAYWHITE)
    draw_button(game)
    rl.EndDrawing()
}

draw_settings :: proc(game: ^Game) {
    
}
