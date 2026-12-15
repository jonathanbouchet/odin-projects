package main

import "core:fmt"
import "core:strings"
import rl "vendor:raylib"

BUTTON_STATE :: enum{
	ACTIVE,
	PRESSED,
}

Ui_Main :: struct {
    ui_container: rl.Rectangle,
    font: rl.Font,
    buttons: [dynamic]Button,
    minimap: MiniMap,
}

Button :: struct {
    position: rl.Vector2,
    textures: [2]rl.Texture2D,
    rotation: f32,
    scale: f32,
    state_changed: bool,
	state: BUTTON_STATE,
}

MiniMap :: struct {
    textures: [7]rl.Texture2D,
}

button_rect :: proc(b: Button) -> rl.Rectangle {
    /* 
    - return the Rectangle associated to that button
    - used for check if mouse has clicked the button
    */
    return rl.Rectangle{b.position.x, b.position.y, f32(b.textures[0].width), f32(b.textures[0].height)}
}

update_button :: proc(b: ^Button) {
    // update mouse state if clicked
    if rl.CheckCollisionPointRec(rl.GetMousePosition(), button_rect(b^)) && rl.IsMouseButtonPressed(.LEFT) {
        b.state_changed = !b.state_changed
		if b.state == .ACTIVE{
			b.state = .PRESSED
		} else {
			b.state = .ACTIVE
		}
        fmt.printfln("current state: %v", b.state_changed)
    }
}

draw_button :: proc(b: Button) {
    current_texture: rl.Texture
    if b.state_changed {
        current_texture = b.textures[1]
    } else {
        current_texture = b.textures[0]
    }
    rl.DrawTextureEx(current_texture, b.position, b.rotation, b.scale, rl.RAYWHITE)
}

draw_minimap :: proc(game: Game, waypoints: [dynamic][2]i32, enemy: Enemy, tmp_path: [dynamic][2]i32) {
    for z in 0 ..< len(game.current_map) {
        for x in 0 ..< len(game.current_map[0]) {
            // pos_ui := rl.Vector2{f32(WIDTH + 2 + x * 10), f32(140 + z * 10)}
            // fmt.printfln("pos_ui: %v", pos_ui)
            // rl.DrawTextureV(game.ui.minimap.textures[game.current_map[z][x]], pos_ui, rl.RAYWHITE)
            // to accomodate the screen resolution: factor 5
            pos_ui := rl.Vector2{f32(WIDTH + 20 + x * 5), f32(140 + z * 5)}
            rl.DrawTextureEx(game.ui.minimap.textures[game.current_map[z][x]], pos_ui, 0.0, 0.5, rl.RAYWHITE)
        }
    }
    // draw player current position
    // player_pos_ui := rl.Vector2{f32(WIDTH + 30 + game.player.grid_pos[0] * 10), f32(270 + game.player.grid_pos[1] * 10)}
    // rl.DrawTextureV(game.ui.minimap.textures[3], player_pos_ui, rl.RAYWHITE)
    player_pos_ui := rl.Vector2{f32(WIDTH + 20 + game.player.grid_pos[0] * 5), f32(140 + game.player.grid_pos[1] * 5)}
    rl.DrawTextureEx(game.ui.minimap.textures[3], player_pos_ui, 0.0, 0.5, rl.RAYWHITE)

    // draw waypoints
    for waypoint in waypoints{
        waypoint_pos := rl.Vector2{f32(WIDTH + 20 + waypoint[0] * 5), f32(140 + waypoint[1] * 5)}
        rl.DrawTextureEx(game.ui.minimap.textures[4], waypoint_pos, 0.0, 0.5, rl.RAYWHITE)        
    }

    // draw enemy
    enemy_pos := rl.Vector2{f32(WIDTH + 20 + enemy.grid_pos[0] * 5), f32(140 + enemy.grid_pos[1] * 5)}
    rl.DrawTextureEx(game.ui.minimap.textures[5], enemy_pos, 0.0, 0.5, rl.RAYWHITE) 
    
    // draw path
    // for p in tmp_path{
    //     pos := rl.Vector2{f32(WIDTH + 20 + p[0] * 5), f32(140 + p[1] * 5)}
    //     rl.DrawTextureEx(game.ui.minimap.textures[6], pos, 0.0, 0.5, rl.RAYWHITE) 
    // }
}

draw_ui :: proc(game: Game, waypoints: [dynamic][2]i32, enemy: Enemy, path: [dynamic][2]i32) {
    rl.DrawTextureRec(
        game.view.texture,
        rl.Rectangle{0, 0, f32(WIDTH), -f32(HEIGHT)},
        rl.Vector2{0, 0},
        rl.WHITE,
    )
    rl.DrawRectangleLinesEx(game.ui.ui_container, 4, OUTLINE_UI)

    // font testing
    player_hp_str := strings.clone_to_cstring(fmt.tprintf("HP\t%v", game.player.hp))
    player_mp_str := strings.clone_to_cstring(fmt.tprintf("MP\t%v", game.player.mp))
    defer delete(player_hp_str)
    defer delete(player_mp_str)
    player_hp_str_pos := rl.Vector2{WIDTH + 10, 20}
    player_mp_str_pos := rl.Vector2{WIDTH + 10, 40}
    font_size: f32 = 20
    spacing: f32 = 1
    rl.DrawTextEx(game.ui.font, player_hp_str, player_hp_str_pos, font_size, spacing, rl.DARKGRAY)
    rl.DrawTextEx(game.ui.font, player_mp_str, player_mp_str_pos, font_size, spacing, rl.DARKGRAY)

    // minimap testing
    draw_minimap(game, waypoints, enemy, path)
}
