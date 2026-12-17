package main

import "core:fmt"
import "core:strings"
import rl "vendor:raylib"

BUTTON_STATE :: enum{
	ACTIVE,
	PRESSED,
}

ITEM_STATE :: enum {
    EQUIPPED,
    FREE,
}

Player_Icon :: struct {
    position: rl.Vector2,
    textures: [5]rl.Texture2D,
    rotation: f32,
    scale: f32,
    state_changed: bool,
}

Frame_Item :: struct {
    position: rl.Vector2,
    texture: rl.Texture2D,
    rotation: f32,
    scale: f32,
    state_changed: bool,
}

Item :: struct {
    position: rl.Vector2,
    texture: rl.Texture2D,
    rotation: f32,
    scale: f32,
    state_changed: bool,
    state: ITEM_STATE,
}

Ui_Main :: struct {
    ui_container: rl.Rectangle,
    font: rl.Font,
    buttons: [dynamic]Button,
    minimap: MiniMap,
    player_icon: Player_Icon,
    items_frame: [2]Frame_Item,
    mirror: Item,
    sword: Item,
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
    player_pos_z := game.player.grid_pos[1]
    player_pos_x := game.player.grid_pos[0]

    for z in 0 ..< len(game.current_map) {
        for x in 0 ..< len(game.current_map[0]) {
    // for z:= player_pos_z - 6 ; z < player_pos_z + 6 ; z+=1 {
    //     for x:= player_pos_x - 6 ; x < player_pos_x + 6 ; x+=1 {
            // pos_ui := rl.Vector2{f32(WIDTH + 2 + x * 10), f32(140 + z * 10)}
            // fmt.printfln("pos_ui: %v", pos_ui)
            // rl.DrawTextureV(game.ui.minimap.textures[game.current_map[z][x]], pos_ui, rl.RAYWHITE)
            // to accomodate the screen resolution: factor 5
            pos_ui := rl.Vector2{f32(WIDTH + UI_MAP_X_OFFSET + x * 4), f32(UI_MAP_Y + z * 4)}
            rl.DrawTextureEx(game.ui.minimap.textures[game.current_map[z][x]], pos_ui, 0.0, 0.4, rl.RAYWHITE)
            // if x >= 0 && z >= 0{
            //     pos_ui := rl.Vector2{f32(WIDTH + UI_MAP_X_OFFSET + x * 5), f32(UI_MAP_Y + z * 5)}
            //     rl.DrawTextureEx(game.ui.minimap.textures[game.current_map[z][x]], pos_ui, 0.0, 0.25, rl.RAYWHITE)
            // }
        }
    }
    // draw player current position
    player_pos_ui := rl.Vector2{f32(WIDTH + UI_MAP_X_OFFSET + game.player.grid_pos[0] * 4), f32(UI_MAP_Y + game.player.grid_pos[1] * 4)}
    rl.DrawTextureEx(game.ui.minimap.textures[3], player_pos_ui, 0.0, 0.4, rl.RAYWHITE)

    // draw waypoints
    for waypoint in waypoints{
        waypoint_pos := rl.Vector2{f32(WIDTH + UI_MAP_X_OFFSET + waypoint[0] * 4), f32(UI_MAP_Y + waypoint[1] * 4)}
        rl.DrawTextureEx(game.ui.minimap.textures[4], waypoint_pos, 0.0, 0.4, rl.RAYWHITE)        
    }

    // draw enemy
    enemy_pos := rl.Vector2{f32(WIDTH + UI_MAP_X_OFFSET + enemy.grid_pos[0] * 4), f32(UI_MAP_Y + enemy.grid_pos[1] * 4)}
    rl.DrawTextureEx(game.ui.minimap.textures[5], enemy_pos, 0.0, 0.4, rl.RAYWHITE) 
    
    // draw path
    // for p in tmp_path{
    //     pos := rl.Vector2{f32(WIDTH + UI_MAP_X_OFFSET + p[0] * 2), f32(UI_MAP_Y + p[1] * 2)}
    //     rl.DrawTextureEx(game.ui.minimap.textures[6], pos, 0.0, 0.25, rl.RAYWHITE) 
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

    player_hp_str := strings.clone_to_cstring(fmt.tprintf("HP\t%v", game.player.hp))
    player_mp_str := strings.clone_to_cstring(fmt.tprintf("MP\t%v", game.player.mp))
    defer delete(player_hp_str)
    defer delete(player_mp_str)
    player_hp_str_pos := rl.Vector2{WIDTH + UI_TEXT_X_OFFSET, UI_TEXT_Y_HP}
    player_mp_str_pos := rl.Vector2{WIDTH + UI_TEXT_X_OFFSET, UI_TEXT_Y_MP}
    font_size: f32 = 20
    spacing: f32 = 1
    // rl.DrawTextEx(game.ui.font, player_hp_str, player_hp_str_pos, font_size, spacing, rl.Color{224, 248, 208, 255})
    // rl.DrawTextEx(game.ui.font, player_mp_str, player_mp_str_pos, font_size, spacing, rl.Color{224, 248, 208, 255})

    // draw player icon
    rl.DrawTextureEx(
        game.ui.player_icon.textures[0] if enemy.state == .PATROL else game.ui.player_icon.textures[1], 
        game.ui.player_icon.position,
        game.ui.player_icon.rotation,
        game.ui.player_icon.scale,
        rl.RAYWHITE,
    )

    // draw item frame
    for item_frame in game.ui.items_frame{
        rl.DrawTextureEx(
            item_frame.texture, 
            item_frame.position, 
            item_frame.rotation, 
            item_frame.scale, 
            rl.RAYWHITE,
        )
    }

    // draw item if equipped
    if game.ui.mirror.state == .EQUIPPED {
        rl.DrawTextureEx(
            game.ui.mirror.texture, 
            game.ui.mirror.position, 
            game.ui.mirror.rotation, 
            game.ui.mirror.scale, 
            rl.RAYWHITE,
        )
    }

    if game.ui.sword.state == .EQUIPPED {
        rl.DrawTextureEx(
            game.ui.sword.texture, 
            game.ui.sword.position, 
            game.ui.sword.rotation, 
            game.ui.sword.scale, 
            rl.RAYWHITE,
        )
    }

    // minimap testing
    draw_minimap(game, waypoints, enemy, path)
}
