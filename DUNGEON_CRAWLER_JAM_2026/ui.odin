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
    start_button: Button,
    restart_button: Button,
    show_hints: Button,
    restart_from_hint_button: Button,
    restart_button_win: Button,
    minimap: MiniMap,
    player_icon: Player_Icon,
    items_frame: [2]Frame_Item,
    mirror: Item,
    sword: Item,
}

MiniMap :: struct {
    textures: [7]rl.Texture2D,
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

draw_button :: proc(b: Button, game: Game) {
    rl.DrawTextEx(
        game.ui.font, 
        b.text, 
        rl.Vector2{b.position[0], b.position[1]}, 
        b.font_size, 
        b.spacing,
        b.current_color,
    )
}

draw_minimap :: proc(game: Game, waypoints: [dynamic][2]i32, enemy: Enemy, tmp_path: [dynamic][2]i32) {
    // player_pos_z := game.player.grid_pos[1]
    // player_pos_x := game.player.grid_pos[0]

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

    player_hp_str := strings.clone_to_cstring(fmt.tprintf("HP\t%v", i32(game.player.hp)))
    player_mp_str := strings.clone_to_cstring(fmt.tprintf("MP\t%v", game.player.mp))
    defer delete(player_hp_str)
    defer delete(player_mp_str)
    player_hp_str_pos := rl.Vector2{WIDTH + UI_TEXT_X_OFFSET, UI_TEXT_Y_HP}
    // player_mp_str_pos := rl.Vector2{WIDTH + UI_TEXT_X_OFFSET, UI_TEXT_Y_MP}
    font_size: f32 = 20
    spacing: f32 = 1
    rl.DrawTextEx(game.ui.font, player_hp_str, player_hp_str_pos, font_size, spacing, rl.Color{224, 248, 208, 255})
    // rl.DrawTextEx(game.ui.font, player_mp_str, player_mp_str_pos, font_size, spacing, rl.Color{224, 248, 208, 255})

    // draw player icon
    player_current_texture: rl.Texture
    switch game.player.hp {
    case 0..<24: 
        player_current_texture = game.ui.player_icon.textures[3]
    case 25..=49:
        player_current_texture = game.ui.player_icon.textures[2]
    case 50..=74:
        player_current_texture = game.ui.player_icon.textures[1]
    case 75..=200:
        player_current_texture = game.ui.player_icon.textures[0]
    case:
        player_current_texture = game.ui.player_icon.textures[4]
        }
    rl.DrawTextureEx(
        player_current_texture, 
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

draw_init :: proc(game: Game){
    rl.BeginDrawing()
    rl.ClearBackground(BACKGROUND)
    game_title_str := strings.clone_to_cstring(fmt.tprint("thEGGeus"))
    game_title_pos := rl.Vector2{30, 60}
    font_size: f32 = 80
    spacing: f32 = 1
    defer delete(game_title_str)
    rl.DrawTextEx(game.ui.font, game_title_str, game_title_pos, font_size, spacing, rl.Color{224, 248, 208, 255})
    draw_button(game.ui.start_button, game)
    rl.EndDrawing()
}

draw_end :: proc(game: Game) {
    rl.BeginDrawing()
    rl.ClearBackground(BACKGROUND)
    dead_str := strings.clone_to_cstring(fmt.tprintf("MEDUSA STONED YOU"))
    defer delete(dead_str)
    rl.DrawTextEx(
        game.ui.font, 
        dead_str, 
        rl.Vector2{10, 60},
        40, 
        1, 
        rl.Color{224, 248, 208, 255},
    )
    draw_button(game.ui.restart_button, game)
    draw_button(game.ui.show_hints, game)
    rl.EndDrawing()
}

draw_won :: proc(game: Game) {
    rl.BeginDrawing()
    rl.ClearBackground(BACKGROUND)
    won_str := strings.clone_to_cstring(fmt.tprintf("MINOTAUR IS VANQUISHED"))
    defer delete(won_str)
    rl.DrawTextEx(
        game.ui.font, 
        won_str, 
        rl.Vector2{5, 60},
        40, 
        1, 
        rl.Color{224, 248, 208, 255},
    )
    draw_button(game.ui.restart_button_win, game)
    rl.EndDrawing()
}

draw_hints :: proc(game: Game){
    rl.BeginDrawing()
    rl.ClearBackground(BACKGROUND)
    hint1 := strings.clone_to_cstring(fmt.tprintf("YOU NEED AN ITEM TO FACE THE MEDUSA"))
    hint2 := strings.clone_to_cstring(fmt.tprintf("ANOTHER ITEM CAN HELP YOU DEFEAT\n THE MINOTAUR"))
    defer delete(hint1)
    defer delete(hint2)
    rl.DrawTextEx(
        game.ui.font, 
        hint1, 
        rl.Vector2{10, 60},
        16, 
        1, 
        rl.Color{224, 248, 208, 255},
    )
    rl.DrawTextEx(
        game.ui.font, 
        hint2, 
        rl.Vector2{10, 100},
        16, 
        1, 
        rl.Color{224, 248, 208, 255},
    )
    draw_button(game.ui.restart_from_hint_button, game)
    rl.EndDrawing()
}

draw_fight :: proc(game: Game) {
    rl.BeginDrawing()
    rl.ClearBackground(BACKGROUND)
    rl.DrawTextureEx(
        game.boss.texture, 
        game.boss.position,
        game.boss.rotation,
        game.boss.scale,
        rl.RAYWHITE,
    )

    // draw boss life 
    boss_current_texture: rl.Texture
    switch game.boss.hp {
    case 1..<24: 
        boss_current_texture = game.boss.heart_textures[3]
    case 25..=49:
        boss_current_texture = game.boss.heart_textures[2]
    case 50..=74:
        boss_current_texture = game.boss.heart_textures[1]
    case 75..=200:
        boss_current_texture = game.boss.heart_textures[0]
    case:
        //dead
        boss_current_texture = game.boss.heart_textures[4]
        }
    heart_position := game.boss.position + rl.Vector2{200, 20}
    rl.DrawTextureEx(
        boss_current_texture, 
        heart_position,
        game.boss.rotation,
        3,
        rl.RAYWHITE,
    )

    // draw boss HP values
    boss_hp_str := strings.clone_to_cstring(fmt.tprintf("HP\t%v", i32(game.boss.hp)))
    defer delete(boss_hp_str)
    boss_hp_str_pos := rl.Vector2{260, 160}
    font_size: f32 = 30
    spacing: f32 = 1
    rl.DrawTextEx(
        game.ui.font, 
        boss_hp_str, 
        boss_hp_str_pos, 
        font_size, 
        spacing, 
        rl.Color{224, 248, 208, 255} if game.boss.hp > 0 else rl.Color{52, 104, 86, 255})

    //draw boss hit boxes
    for hb in game.boss.hit_boxes{
        rl.DrawRectangleLinesEx(hb, 2, rl.RED)
    }

    // draw boss timer
    boss_timer_str := strings.clone_to_cstring(fmt.tprintf("COUNTDOWN\t%v", i32(game.boss_duration)))
    defer delete(boss_timer_str)
    boss_timer_str_pos := rl.Vector2{0, 20}
    rl.DrawTextEx(
        game.ui.font, 
        boss_timer_str, 
        boss_timer_str_pos, 
        font_size, 
        spacing, 
        rl.Color{224, 248, 208, 255})
    rl.EndDrawing()
}
