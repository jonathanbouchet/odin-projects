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
    story_button: Button,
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

draw_minimap :: proc(game: Game, waypoints: [dynamic][2]i32, enemy: Enemy) {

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
    // for waypoint in waypoints{
    //     waypoint_pos := rl.Vector2{f32(WIDTH + UI_MAP_X_OFFSET + waypoint[0] * 4), f32(UI_MAP_Y + waypoint[1] * 4)}
    //     rl.DrawTextureEx(game.ui.minimap.textures[4], waypoint_pos, 0.0, 0.4, rl.RAYWHITE)        
    // }

    // draw enemy
    enemy_pos := rl.Vector2{f32(WIDTH + UI_MAP_X_OFFSET + enemy.grid_pos[0] * 4), f32(UI_MAP_Y + enemy.grid_pos[1] * 4)}
    rl.DrawTextureEx(game.ui.minimap.textures[5], enemy_pos, 0.0, 0.4, rl.RAYWHITE) 
}

draw_ui :: proc(game: Game, waypoints: [dynamic][2]i32, enemy: Enemy) {
    rl.DrawTextureRec(
        game.view.texture,
        rl.Rectangle{0, 0, f32(WIDTH), -f32(HEIGHT)},
        rl.Vector2{0, 0},
        rl.WHITE,
    )
    rl.DrawRectangleLinesEx(game.ui.ui_container, 4, OUTLINE_UI)

    player_hp_str := strings.clone_to_cstring(fmt.tprintf("HP\t%v", i32(game.player.hp)))
    defer delete(player_hp_str)
    player_hp_str_pos := rl.Vector2{WIDTH + UI_TEXT_X_OFFSET, UI_TEXT_Y_HP}
    boss_hp_str := strings.clone_to_cstring(fmt.tprintf("BOSS\t%v", i32(game.boss.hp)))
    defer delete(boss_hp_str)
    boss_hp_str_pos := rl.Vector2{WIDTH + UI_TEXT_X_OFFSET, UI_TEXT_Y_HP + 20}
    font_size: f32 = 15
    spacing: f32 = 1
    rl.DrawTextEx(game.ui.font, player_hp_str, player_hp_str_pos, font_size, spacing, rl.Color{224, 248, 208, 255})
    rl.DrawTextEx(game.ui.font, boss_hp_str, boss_hp_str_pos, font_size, spacing, rl.Color{224, 248, 208, 255})

    // draw player icon
    player_current_texture: rl.Texture
    switch game.player.hp {
    case 0..<24: 
        player_current_texture = game.ui.player_icon.textures[3]
    case 25..=49:
        player_current_texture = game.ui.player_icon.textures[2]
    case 50..=98:
        player_current_texture = game.ui.player_icon.textures[1]
    case 100..=200:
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
    draw_minimap(game, waypoints, enemy)
}

draw_story :: proc(game: Game){
    rl.BeginDrawing()
    rl.ClearBackground(BACKGROUND)
    game_str_1 := strings.clone_to_cstring(fmt.tprint("you are ThEGGeus, tasked to kill the Minotaur"))
    game_str_2 := strings.clone_to_cstring(fmt.tprint("Hovever the beast get echoes of it,"))
    game_str_3 := strings.clone_to_cstring(fmt.tprint("and asked his beloved friend, Medusa, to help him"))
    game_str_4 := strings.clone_to_cstring(fmt.tprint("Enter his maze, avoid the medusas that will"))
    game_str_5 := strings.clone_to_cstring(fmt.tprint("transform you into stone if detected, "))
    game_str_6 := strings.clone_to_cstring(fmt.tprint("and killed the half-man, half-bull"))
    game_str_7 := strings.clone_to_cstring(fmt.tprint("CONTROLS movement: WASD, camera: arrow keys"))
    game_str1_pos := rl.Vector2{20, 10}
    game_str2_pos := rl.Vector2{60, 30}
    game_str3_pos := rl.Vector2{5, 50}
    game_str4_pos := rl.Vector2{20, 70}
    game_str5_pos := rl.Vector2{60, 90}
    game_str6_pos := rl.Vector2{70, 110}
    game_str7_pos := rl.Vector2{10, 200}
    font_size: f32 = 15
    spacing: f32 = 1
    defer delete(game_str_1)
    defer delete(game_str_2)
    defer delete(game_str_3)
    defer delete(game_str_4)
    defer delete(game_str_5)
    defer delete(game_str_6)
    defer delete(game_str_7)
    rl.DrawTextEx(game.ui.font, game_str_1, game_str1_pos, font_size, spacing, rl.Color{224, 248, 208, 255})
    rl.DrawTextEx(game.ui.font, game_str_2, game_str2_pos, font_size, spacing, rl.Color{224, 248, 208, 255})
    rl.DrawTextEx(game.ui.font, game_str_3, game_str3_pos, font_size, spacing, rl.Color{224, 248, 208, 255})
    rl.DrawTextEx(game.ui.font, game_str_4, game_str4_pos, font_size, spacing, rl.Color{224, 248, 208, 255})
    rl.DrawTextEx(game.ui.font, game_str_5, game_str5_pos, font_size, spacing, rl.Color{224, 248, 208, 255})
    rl.DrawTextEx(game.ui.font, game_str_6, game_str6_pos, font_size, spacing, rl.Color{224, 248, 208, 255})
    rl.DrawTextEx(game.ui.font, game_str_7, game_str7_pos, font_size, spacing, rl.Color{224, 248, 208, 255})
    draw_button(game.ui.start_button, game)
    rl.EndDrawing()
}

draw_init :: proc(game: Game){
    rl.BeginDrawing()
    rl.ClearBackground(BACKGROUND)
    game_title_str := strings.clone_to_cstring(fmt.tprint("THEGGEUS"))
    game_title_pos := rl.Vector2{30, 60}
    font_size: f32 = 80
    spacing: f32 = 1
    defer delete(game_title_str)
    rl.DrawTextEx(game.ui.font, game_title_str, game_title_pos, font_size, spacing, rl.Color{224, 248, 208, 255})
    draw_button(game.ui.story_button, game)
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
    won_str := strings.clone_to_cstring(fmt.tprintf("MINOTAUR IS DEAD"))
    defer delete(won_str)
    rl.DrawTextEx(
        game.ui.font, 
        won_str, 
        rl.Vector2{40, 60},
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
    hint2 := strings.clone_to_cstring(fmt.tprintf("ANOTHER ITEM CAN HELP YOU DEFEAT THE MINOTAUR"))
    defer delete(hint1)
    defer delete(hint2)
    rl.DrawTextEx(
        game.ui.font, 
        hint1, 
        rl.Vector2{50, 60},
        16, 
        1, 
        rl.Color{224, 248, 208, 255},
    )
    rl.DrawTextEx(
        game.ui.font, 
        hint2, 
        rl.Vector2{5, 100},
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
    case 50..=99:
        boss_current_texture = game.boss.heart_textures[1]
    case 100..=200:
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
    // for hb in game.boss.hit_boxes{
    //     rl.DrawRectangleLinesEx(hb, 2, rl.RED)
    // }
    // if (game.boss_duration>=2.5 && game.boss_duration<3) || (game.boss_duration>=1 && game.boss_duration<1.5) {
    //     rl.DrawRectangleLinesEx(game.boss.hit_boxes[0], 2, rl.Color{52, 104, 86, 255})
    // }
    // if (game.boss_duration>=2 && game.boss_duration<2.5) || (game.boss_duration>=0.5 && game.boss_duration<1.){
    //     rl.DrawRectangleLinesEx(game.boss.hit_boxes[1], 2, rl.Color{52, 104, 86, 255})
    // }
    // if (game.boss_duration>=1.5 && game.boss_duration<2) || (game.boss_duration>=0 && game.boss_duration<0.5){
    //     rl.DrawRectangleLinesEx(game.boss.hit_boxes[2], 2, rl.Color{52, 104, 86, 255})
    // }
    if game.boss_duration>=2 && game.boss_duration<3{
        rl.DrawRectangleLinesEx(game.boss.hit_boxes[0], 2, rl.Color{52, 104, 86, 255})
    }
    if game.boss_duration>=1 && game.boss_duration<2{
        rl.DrawRectangleLinesEx(game.boss.hit_boxes[1], 2, rl.Color{52, 104, 86, 255})
    }
    if game.boss_duration>=0 && game.boss_duration<1{
        rl.DrawRectangleLinesEx(game.boss.hit_boxes[2], 2, rl.Color{52, 104, 86, 255})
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
