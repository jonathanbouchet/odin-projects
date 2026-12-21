package game

import "core:fmt"
import "core:math"
import "core:math/linalg"
import "core:strings"
import rl "vendor:raylib"
import "core:c"

TILE_SIZE :: 1.0
TILE_WIDTH :: 32
MAP_W :: 15
MAP_H :: 15
MOVE_SPEED :: 8.0 // Interpolation speed for movement
TURN_SPEED :: 8.0 // Interpolation speed for rotation
BACKGROUND :: rl.Color{8, 24, 32, 255}
BACKGROUND_UI :: rl.Color{8, 24, 32, 255}
OUTLINE_UI :: rl.Color{224, 248, 208, 255}
CROSSHAIR :: rl.Color{57, 255, 20, 255}

WIDTH :: 320
HEIGHT :: 240
WIDTH_UI :: 80
WIDTH_FULL :: 400
HEIGHT_FULL:: 240
UI_MAP_X_OFFSET :: 10
UI_MAP_Y :: 170
UI_TEXT_X_OFFSET :: 5
UI_TEXT_Y_HP :: 10
UI_TEXT_Y_MP :: 30

// SHADER FILE
Lighting :: struct {
    light_direction_loc: i32,
    light_color_loc: i32,
    ambient_color_loc: i32,
    light_direction: [3]f32,
    light_color: [3]f32,
    ambient_color: [3]f32,
}

set_lighting :: proc(game: ^Game){
    light: Lighting
    light.light_direction = {0, 0, 0} // initial values at 0 completely disable the shader
	light.light_color = {1.0, 1.0, 1.0}
    light.ambient_color = {1.0, 1.0, 1.0}

    light.light_direction_loc = rl.GetShaderLocation(game.shader, "lightDirection")
    light.light_color_loc = rl.GetShaderLocation(game.shader, "lightColor")
    light.ambient_color_loc = rl.GetShaderLocation(game.shader, "ambientColor")

    game.lighting = light
}

add_shader_to_model :: proc(game: ^Game) {
    model_names := [8]string{"wall", "floor", "ceiling", "door", "enemy", "mirror", "sword", "wall_int"}
    for model_name in model_names{
        // fmt.printfln("model name: %v", model_name)
        for i in 0..<int(game.models[model_name].materialCount){
            game.models[model_name].materials[i].shader = game.shader
        }
    }
}

update_shader_values :: proc(game: ^Game){
    ld: ^[3]f32 = &game.lighting.light_direction
    lc: ^[3]f32 = &game.lighting.light_color
    ac: ^[3]f32 = &game.lighting.ambient_color
    rl.SetShaderValue(
        game.shader,
        int(game.lighting.light_direction_loc),
        ld,
        rl.ShaderUniformDataType.VEC3,
    )
    rl.SetShaderValue(
        game.shader,
        int(game.lighting.light_color_loc),
        lc,
        rl.ShaderUniformDataType.VEC3,
    )
    rl.SetShaderValue(
        game.shader,
        int(game.lighting.ambient_color_loc),
        ac,
        rl.ShaderUniformDataType.VEC3,
    )
}

// BOSS FILE
BossState :: enum {
    ALIVE,
    DEAD,
}

Boss :: struct {
    position: rl.Vector2,
    texture: rl.Texture,
    hit_boxes: [3]rl.Rectangle,
    state: BossState,
    rotation: f32,
    scale: f32,
    hp: f32,
    heart_textures: [5]rl.Texture,
}

update_fight :: proc(game: ^Game, enemy: ^Enemy) -> bool {
	has_played: bool = false
	if !has_played{
		factor_sword: f32 = 1.5 if game.ui.sword.state == .EQUIPPED else 1.0
		for hb, idx in game.boss.hit_boxes{
			if rl.CheckCollisionPointRec(rl.GetMousePosition(), hb) && rl.IsMouseButtonPressed(.LEFT){
				if idx == 0 {
					// head
					game.boss.hp -= (15*factor_sword)
					has_played = true
					game.state = .RUN
					restart(game, enemy)
					if game.boss.hp <= 0 {
						game.state = .WON
					}
				} else if idx == 1 {
					// torse
					game.boss.hp -= (10*factor_sword)
					has_played = true
					game.state = .RUN
					restart(game, enemy)
					if game.boss.hp <= 0 {
						game.state = .WON
					}
				} else if idx == 2 {
					// leg
					game.boss.hp -= (5*factor_sword)
					has_played = true
					game.state = .RUN
					restart(game, enemy)
					if game.boss.hp <= 0 {
						game.state = .WON
					}
				}
			}
        }
    }
	return has_played
}

// ENEMY FILE
PatrolState :: enum {
    PATROL,
    CHASE,
    ATTACK,
    DEAD,
}

WayPoints :: struct {
    data: [dynamic][2]i32,
}

Enemy :: struct {
	grid_pos:   [2]i32,
    position:   rl.Vector3,
    state: PatrolState,
    patrol_speed:  f32,
    chase_speed:  f32,
    has_reached_target: bool,
    detection_area: f32,
    player_detected: bool,
    path: [dynamic][2]i32,
    waypoint_id: ^i32,
}

enemy_grid_to_world :: proc(enemy: ^Enemy) {
    x: f32 = (f32(enemy.grid_pos[0]) + 0.5) * TILE_SIZE
	y: f32 = (f32(enemy.grid_pos[1]) + 0.5) * TILE_SIZE
    enemy.position = rl.Vector3{x, TILE_SIZE/2, y}
}

move_enemy :: proc(enemy: ^Enemy, game: ^Game){
    dt := rl.GetFrameTime()
    target: [2]i32

    if enemy.state == .CHASE {
        target = [2]i32{i32(game.player.grid_pos[0]), i32(game.player.grid_pos[1])} 
        current := rl.Vector2{(f32(target[0]) + 0.5)*TILE_WIDTH, (f32(target[1]) + 0.5)*TILE_WIDTH}
        enemy_pos := rl.Vector2{f32(enemy.position[0])*TILE_WIDTH, f32(enemy.position[2])*TILE_WIDTH} //3D
        dist_squared := rl.Vector2Distance(current, enemy_pos)
        if game.ui.mirror.state == .EQUIPPED{
            // can fight the boss
            game.state = .BOSS
        } else if dist_squared < 32 {
            game.player.hp -= 0.5
            // chekcing if game has ending
            if game.player.hp <= 0 {
                game.state = .END
            }
        }
    } else {
        target = enemy.path[enemy.waypoint_id^]
    }

    current := rl.Vector2{(f32(target[0]) + 0.5)*TILE_WIDTH, (f32(target[1]) + 0.5)*TILE_WIDTH}
    enemy_pos := rl.Vector2{f32(enemy.position[0])*TILE_WIDTH, f32(enemy.position[2])*TILE_WIDTH} //3D

    dir_x := (current[0] - enemy_pos[0])
    dir_y := (current[1] - enemy_pos[1])

    dist_squared := rl.Vector2Distance(current, enemy_pos)
    // fmt.printfln("in move enemy, enemy position :%v, target position:%v, distance:%v", enemy_pos, current, dist_squared)

    // updating world position
    enemy.position[0] += (f32(dir_x) / dist_squared) * enemy.patrol_speed * dt
    enemy.position[2] += (f32(dir_y) / dist_squared) * enemy.patrol_speed * dt

    // updating grid position
    enemy.grid_pos = [2]i32{i32(math.floor(enemy.position[0])), i32(math.floor(enemy.position[2]))}
}

search_player :: proc(enemy: ^Enemy, game: ^Game) {
    player_pos := rl.Vector2{(f32(game.player.grid_pos[0]) + 0.5)*TILE_WIDTH, (f32(game.player.grid_pos[1]) + 0.5)*TILE_WIDTH} 
    enemy_pos := rl.Vector2{f32(enemy.position[0])*TILE_WIDTH, f32(enemy.position[2])*TILE_WIDTH}
    dist_squared := rl.Vector2Distance(player_pos, enemy_pos)
    if dist_squared < enemy.detection_area {
        enemy.player_detected = true
        enemy.state = .CHASE
    } else {
        enemy.player_detected = false
        enemy.state = .PATROL
     }
}

update_enemy :: proc(enemy: ^Enemy, game: ^Game) {
    // search for player first
    search_player(enemy, game)
    current: rl.Vector2
    if enemy.state == .CHASE{
        current = rl.Vector2{(f32(game.player.grid_pos[0]) + 0.5)*TILE_WIDTH, (f32(game.player.grid_pos[1]) + 0.5)*TILE_WIDTH} 
    } else {
        // position of waypoint: conversion tile frame to world 
        // location at the center of the tile
        current = rl.Vector2{(f32(enemy.path[enemy.waypoint_id^][0]) + 0.5)*TILE_WIDTH, (f32(enemy.path[enemy.waypoint_id^][1]) + 0.5)*TILE_WIDTH} 
    }

    // position of enemy: conversion tile frame to world
    // location at the center of the tile
    // enemy.position is a 3D vector where y is fixed at half a tile
    // x -> x, y -> z
    // no offset by half a tile because it is propagated from the first enemy_grid_to_world
    enemy_pos := rl.Vector2{f32(enemy.position[0])*TILE_WIDTH, f32(enemy.position[2])*TILE_WIDTH}
    dist_squared := rl.Vector2Distance(current, enemy_pos)
    // fmt.printfln("target id %v, pos: %v, enemy pos: %v, dist squared: %v", enemy.waypoint_id^, current, enemy_pos, dist_squared)

    if true {
        if enemy.state == .CHASE {
            move_enemy(enemy, game)
        } else if dist_squared > 16 && enemy.state == .PATROL {
            // threshold is half a TILE size
            // fmt.printfln("moving to waypoint %v, distance: %v, current: %v, player: %v", enemy.waypoint_id^, dist_squared, current, enemy_pos)
            move_enemy(enemy, game)
        } else if game.state == .RUN {
            // enemy has reached the current waypoint in the path, go to the next one
            // fmt.printfln("current waypoint id: %v, reached at distance: %v", enemy.waypoint_id^, dist_squared)
            if enemy.waypoint_id^ >= i32(len(enemy.path)) - 1 {
                enemy.waypoint_id^ = 0
            } else {
                enemy.waypoint_id^ += 1
            }
        }
    }
}

draw_enemy :: proc(enemy: Enemy, game: Game) {
    pos := grid_to_world({enemy.grid_pos[0], enemy.grid_pos[1]}, 0)
    enemy_pos := rl.Vector3{pos.x, TILE_SIZE / 2.0, pos.z}
    rl.DrawModelEx(game.models["enemy"], enemy_pos, rl.Vector3{0, 1, 0}, 0.0, 1.0, rl.RAYWHITE)
}

draw_enemy_world :: proc(enemy: Enemy, game: Game) {
    rl.DrawModelEx(game.models["enemy"], enemy.position, rl.Vector3{0, 1, 0}, 0.0, 1.0, rl.RAYWHITE)
    // start_pos := rl.Vector3{enemy.position[0], 0.0 ,enemy.position[2]}
    // end_pos := rl.Vector3{enemy.position[0], 0.01 ,enemy.position[2]}
    // detection area is 1 to 3 units 3D world
    // rl.DrawCylinderEx(
    //     start_pos,
    //      end_pos, 
    //      2.19, 
    //      2.2, 
    //      10, 
    //      rl.Color{255, 0, 0, 100} if enemy.state == .CHASE else rl.Color{0, 255, 0, 100},
    // )
    r1 := rl.Vector3{enemy.position[0], 0.1 ,enemy.position[2]}
    rl.DrawCircle3D(
        r1, 
        3.0, 
        rl.Vector3{1, 0, 0}, 
        90, 
        rl.Color{255, 0, 0, 100} if enemy.state == .CHASE else rl.Color{0, 255, 0, 100})
}

// UI FILE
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
    rl.DrawTextureEx(game.ui.minimap.textures[2], enemy_pos, 0.0, 0.4, rl.RAYWHITE) 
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
    game_str_3 := strings.clone_to_cstring(fmt.tprint("and asked his beloved friend, Medusa, to help him."))
    game_str_4 := strings.clone_to_cstring(fmt.tprint("Enter his maze, avoid the medusas that will"))
    game_str_5 := strings.clone_to_cstring(fmt.tprint("transform you into stone if detected, "))
    game_str_6 := strings.clone_to_cstring(fmt.tprint("and killed the half-man, half-bull"))
    game_str_7 := strings.clone_to_cstring(fmt.tprint("CONTROLS movement: WASD, camera: arrow keys"))
    game_str1_pos := rl.Vector2{20, 10}
    game_str2_pos := rl.Vector2{60, 30}
    game_str3_pos := rl.Vector2{5, 50}
    game_str4_pos := rl.Vector2{20, 90}
    game_str5_pos := rl.Vector2{60, 110}
    game_str6_pos := rl.Vector2{70, 130}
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

// GAME FILE

// Cardinal directions: 0 = North (-Z), 1 = East (+X), 2 = South (+Z), 3 = West (-X)
DIR_VECTORS := [4][2]i32 {
	{0, -1}, // North
	{1, 0}, // East
	{0, 1}, // South
	{-1, 0}, // West
}

Game_State :: enum {
    INIT,
    INTRO,
    HINT,
    RUN,
    BOSS,
    WON,
    END,
}

Item_Game :: struct {
    id: i32,
    grid_pos: [2]i32,
    world_pos: rl.Vector3,
    name: string,
    bounding_box: rl.BoundingBox,
    rotation: f32,
    rotation_speed: f32,
}

Dungeon_Data :: [MAP_W][MAP_H]i32

Map_Data :: struct {
    data: [dynamic][MAP_W][MAP_H]i32,
}

Player :: struct {
	grid_pos:    [2]i32,
	facing:      int, // 0..3
	visual_pos:  rl.Vector3,
	visual_yaw:  f32,
	target_yaw:  f32,
	eye_height:  f32,
	next_tile: i32,
	hp: f32,
    is_colliding: bool,
    collider_name: string,
}

Game :: struct {
    maps: Map_Data, // game maps:  1 = Wall, 0 = Floor, 2 = Door
    debug: bool, // flag to show fps, current level, screen mid-lines
    tile_debug: bool, // flag to show tile model cube wires
    current_map: Dungeon_Data, // current map used
    current_map_id: int, // index of the current map used
    view: rl.RenderTexture2D, // 'playable' view dimension with respect the all game window
    ui: Ui_Main,
    player: Player, // player
    models: map[string]rl.Model, // models used by tiles,
    shader: rl.Shader,
    camera: rl.Camera3D,
    lighting: Lighting,
    items: [dynamic]Item_Game,
    state: Game_State,
    boss: Boss,
    boss_duration: f32,
    background_music: rl.Music,
    steps_music: rl.Music,
    pickup_music: rl.Music,
}

load_and_make_model :: proc(path: string, dim: rl.Vector3) -> rl.Model {
    /*
    - load a static texture and aaply it to a Model
    */
    path_cstring := strings.clone_to_cstring(path)
    defer delete(path_cstring)
    texture := rl.LoadTexture(path_cstring) // 32x32 pixels minimalist
    model := rl.LoadModelFromMesh(rl.GenMeshCube(dim.x, dim.y, dim.z)) // full cube
    model.materials[0].maps[rl.MaterialMapIndex.ALBEDO].texture = texture
	return model
}

is_walkable :: proc(game: Game, x, z: i32) -> bool {
	if z < 0 || z >= len(game.current_map) || x < 0 || x >= len(game.current_map[0]) {
		return false
	}
	return game.current_map[z][x] == 0
}

get_tile_id :: proc(game: Game, x, z: i32) -> i32 {
	return game.current_map[z][x]
}

grid_to_world :: proc(grid_pos: [2]i32, y: f32) -> rl.Vector3 {
	return {(f32(grid_pos.x) + 0.5) * TILE_SIZE, y, (f32(grid_pos.y) + 0.5) * TILE_SIZE}
}

grid_to_world_offset :: proc(grid_pos: [2]i32, y: f32) -> rl.Vector3 {
	return {f32(grid_pos.x) * TILE_SIZE, y, f32(grid_pos.y) * TILE_SIZE}
}

find_door_tile :: proc(m: Dungeon_Data) -> [2]i32 {
    tmp : [2]i32
    for z in 0 ..< len(m) {
        for x in 0 ..< len(m[0]) {
            if m[z][x] == 2 {
                tmp[0] = i32(z)
                tmp[1] = i32(x)
                break
            }
        }
    }
    return tmp
}

update_game :: proc(game: ^Game) {
    dt := rl.GetFrameTime()

    // 1. Handle Turn Input (90-degree increments)
    if rl.IsKeyPressed(.Q) || rl.IsKeyPressed(.LEFT) {
        game.player.facing = (game.player.facing + 3) % 4 // Wrap -1 to 3
        game.player.target_yaw -= math.PI / 2.0
    }
    if rl.IsKeyPressed(.E) || rl.IsKeyPressed(.RIGHT) {
        game.player.facing = (game.player.facing + 1) % 4
        game.player.target_yaw += math.PI / 2.0
    }

    // 2. Handle Grid Movement Input
    move_dir := [2]i32{0, 0}
    fwd := DIR_VECTORS[game.player.facing]
    right := DIR_VECTORS[(game.player.facing + 1) % 4]

    if rl.IsKeyPressed(.W) || rl.IsKeyPressed(.UP) {
        move_dir = fwd
    } else if rl.IsKeyPressed(.S) || rl.IsKeyPressed(.DOWN) {
        move_dir = -fwd
    } else if rl.IsKeyPressed(.D) {
        move_dir = right
    } else if rl.IsKeyPressed(.A) {
        move_dir = -right
    }

    // Apply move if destination tile is clear
    if move_dir != {0, 0} {
        next_x := game.player.grid_pos.x + move_dir.x
        next_z := game.player.grid_pos.y + move_dir.y
        if is_walkable(game^, next_x, next_z) {
            game.player.grid_pos = {next_x, next_z}
        }
        // get next tile_id
        game.player.next_tile = get_tile_id(game^, next_x, next_z)
        // rl.UpdateMusicStream(game.steps_music)
    }

    // 3. Smoothly Interpolate Visuals to Match Logical Grid State
    target_world_pos := grid_to_world(game.player.grid_pos, game.player.eye_height)
    game.player.visual_pos = linalg.lerp(game.player.visual_pos, target_world_pos, 1.0 - math.exp(-MOVE_SPEED * dt))
    game.player.visual_yaw = math.lerp(game.player.visual_yaw, game.player.target_yaw, 1.0 - math.exp(-TURN_SPEED * dt))
    
    // 4. Update Raylib Camera3D
    // Facing 0 (North) corresponds to -Z, Facing 1 (East) to +X
    look_dir := rl.Vector3 {
        math.sin(game.player.visual_yaw),
        0,
        -math.cos(game.player.visual_yaw),
    }
    game.camera.position = game.player.visual_pos
    game.camera.target = game.player.visual_pos + look_dir
}

update_collision :: proc(game: ^Game) {
    game.player.is_colliding = false
    game.player.collider_name = ""
    for item, index in game.items {
        item_bb:= item.bounding_box
        player_pos_min := grid_to_world_offset(game.player.grid_pos, 0)
        player_pos_world := rl.Vector3{
            player_pos_min.x + 0.5, 
            TILE_SIZE / 3.0, 
            player_pos_min.z + 0.5,
        }
        player_bb := rl.BoundingBox{
            player_pos_world, 
            player_pos_world + rl.Vector3{0.25, 1, 0.25},
        }
        if rl.CheckCollisionBoxes(item_bb, player_bb) {
            // fmt.printfln("collision between player bb %v and %v bb %v", player_bb, item.name, item.bounding_box)
			rl.UpdateMusicStream(game.pickup_music)
            game.player.is_colliding = true
            game.player.collider_name = item.name
            if item.name == "mirror" {
                game.ui.mirror.state = .EQUIPPED
                ordered_remove(&game.items, index)
            } else if item.name == "sword" {
                game.ui.sword.state = .EQUIPPED
                if len(game.items) > 1 {
                    ordered_remove(&game.items, index)
                } else {
                    ordered_remove(&game.items, index)
                }
            } else {
                fmt.printfln("unknowm item, something wrong")
            }
        }
    }
}

draw_level :: proc(game: Game) {
    for z:i32=0; z < len(game.current_map) ; z+=1 {
        for x:i32=0; x < len(game.current_map[0]) ; x+=1 {
            world_pos := grid_to_world({x, z}, 0)
            world_pos_ceiling := grid_to_world({x, z}, 1)
            if game.current_map[z][x] == 1 {
                wall_pos := rl.Vector3{world_pos.x, TILE_SIZE / 2.0, world_pos.z}
                rl.DrawModelEx(game.models["wall"], wall_pos, rl.Vector3{0, 1, 0}, 0.0, 1.0, rl.RAYWHITE)
                if game.tile_debug{
                    rl.DrawCubeWires(wall_pos, TILE_SIZE, TILE_SIZE, TILE_SIZE, rl.RED)
                }
            } else if game.current_map[z][x] == 3 {
                door_pos := rl.Vector3{world_pos.x, TILE_SIZE / 2.0, world_pos.z}
                rl.DrawModelEx(game.models["wall_int"], door_pos, rl.Vector3{0, 1, 0}, 0.0, 1.0, rl.RAYWHITE)
            } else {
                rl.DrawModelEx(game.models["ceiling"], world_pos_ceiling, rl.Vector3{1, 0, 0}, 0.0, 1.0, rl.RAYWHITE)
                rl.DrawModelEx(game.models["floor"], world_pos, rl.Vector3{1, 0, 0}, 0.0, 1.0, rl.RAYWHITE)
            }
        }
    }
}

draw_items :: proc(game: Game, dt: f32) {
    for &item in game.items {
        item.rotation += dt * item.rotation_speed
        rl.DrawModelEx(game.models[item.name], item.world_pos, rl.Vector3{0, 1, 0}, item.rotation, 0.75, rl.RAYWHITE)
        // center := (item.bounding_box.max + item.bounding_box.min) / 2
        // rl.DrawCubeWiresV(center, rl.Vector3{1.0, 1.0, 1.0}, rl.PINK)
    }
}

defer_delete :: proc(game: Game) {
    // cleanup when the game closes
    defer delete(game.models)
	defer rl.UnloadShader(game.shader)
	defer rl.UnloadModel(game.models["wall"])
    defer rl.UnloadModel(game.models["wall_int"])
	defer rl.UnloadModel(game.models["floor"])
	defer rl.UnloadModel(game.models["ceiling"])
    defer rl.UnloadModel(game.models["door"])
    defer rl.UnloadModel(game.models["enemy"])
    defer rl.UnloadModel(game.models["mirror"])
    defer rl.UnloadModel(game.models["sword"])
    for icon in game.ui.minimap.textures {
        defer rl.UnloadTexture(icon)
    }

	defer rl.UnloadTexture(game.models["wall"].materials[0].maps[rl.MaterialMapIndex.ALBEDO].texture)
    defer rl.UnloadTexture(game.models["wall_int"].materials[0].maps[rl.MaterialMapIndex.ALBEDO].texture)
	defer rl.UnloadTexture(game.models["floor"].materials[0].maps[rl.MaterialMapIndex.ALBEDO].texture)
	defer rl.UnloadTexture(game.models["ceiling"].materials[0].maps[rl.MaterialMapIndex.ALBEDO].texture)
    defer rl.UnloadTexture(game.models["door"].materials[0].maps[rl.MaterialMapIndex.ALBEDO].texture)
    defer rl.UnloadTexture(game.models["enemy"].materials[0].maps[rl.MaterialMapIndex.ALBEDO].texture)
    defer rl.UnloadTexture(game.models["sword"].materials[0].maps[rl.MaterialMapIndex.ALBEDO].texture)
    defer rl.UnloadTexture(game.models["mirror"].materials[0].maps[rl.MaterialMapIndex.ALBEDO].texture)
	defer rl.UnloadFont(game.ui.font)
}

make_mirror :: proc() -> Item_Game {
    mirror := Item_Game{
		id = 0,
		grid_pos = {4, 4},
		name = "mirror",
        rotation_speed = 120,
	}
	mirror_position_min: rl.Vector3 = grid_to_world_offset(mirror.grid_pos, 0)
	mirror.world_pos = rl.Vector3{
		mirror_position_min.x + 0.5, 
		TILE_SIZE / 3.0, 
		mirror_position_min.z + 0.5,
	}
	mirror.bounding_box = rl.BoundingBox{
		mirror_position_min, 
		mirror_position_min + rl.Vector3{0.5, 1, 0.5},
	}
    return mirror
}

make_sword :: proc() -> Item_Game {
    sword := Item_Game{
		id = 1,
		grid_pos = {9, 13},
		name = "sword",
        rotation_speed = -150,
	}
	sword_position_min: rl.Vector3 = grid_to_world_offset(sword.grid_pos, 0)
	sword.world_pos = rl.Vector3{
		sword_position_min.x + 0.5, 
		TILE_SIZE / 3.0, 
		sword_position_min.z + 0.5,
	}
	sword.bounding_box = rl.BoundingBox{
		sword_position_min, 
		sword_position_min + rl.Vector3{1, 1, 1},
	}
    return sword
}

restart :: proc(game: ^Game, enemy: ^Enemy) {
    game.ui.mirror.state = .FREE
    game.ui.sword.state = .FREE
    {
        if len(game.items) == 0{
            append(&game.items, make_mirror())
            append(&game.items, make_sword())
        } else if len(game.items) == 1{
            if game.items[0].name =="mirror"{
                append(&game.items, make_sword())
            } else {
                append(&game.items, make_mirror())
            }
        }
    }
    enemy.grid_pos = {1, 10} // TO DO: randomize
    enemy_grid_to_world(enemy)
    enemy.state = .PATROL
    game.ui.story_button.state = .ACTIVE
    game.ui.start_button.state = .ACTIVE
    game.ui.restart_button.state = .ACTIVE
    game.ui.show_hints.state = .ACTIVE
    game.ui.restart_from_hint_button.state = .ACTIVE
    game.ui.restart_button_win.state = .ACTIVE
}

run: bool
game: Game
camera: rl.Camera3D
font: rl.Font
map_data: Map_Data
p: Player
enemy: Enemy
waypoint_id: i32
boss: Boss
story_button : Button
start_button: Button
restart_button : Button
hints_button: Button
restart_hint_button: Button
restart_button_win: Button
ui_main : Ui_Main
minimap: MiniMap
player_icon: Player_Icon
items_frame: [2]Frame_Item
mirror: Item
sword: Item
waypoints_data: [dynamic][2]i32
phase_result: bool = false
dt: f32

init :: proc() { 
    run = true
    rl.SetConfigFlags({.MSAA_4X_HINT, .VSYNC_HINT, .WINDOW_HIGHDPI})
    rl.InitWindow(WIDTH_FULL, HEIGHT_FULL, "dungeon crawler jam 2026: ThEGGeus")
    rl.SetTargetFPS(60)
	rl.InitAudioDevice()
    font = rl.LoadFontEx("assets/Greek-Freak.ttf", 64, nil, 0)

	append(&map_data.data, [MAP_W][MAP_H]i32{
		{1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1},
		{1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1},
		{1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1},
		{1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1},
		{1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1},
		{1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1},
		{1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1},
		{1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1},
		{1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1},
		{1, 0, 0, 0, 0, 0, 0, 0, 0, 3, 3, 3, 0, 0, 1},
		{1, 0, 0, 0, 0, 0, 0, 0, 0, 3, 3, 3, 0, 0, 1},
		{1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1},
		{1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1},
		{1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1},
		{1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1},
	})
	// defer delete(map_data.data)

	p = Player {
		grid_pos   = {1, 10},
		facing     = 0, // facing north
		eye_height = TILE_SIZE / 2,
		hp = 100,
	}
	p.visual_pos = grid_to_world(p.grid_pos, p.eye_height)
	p.target_yaw = f32(p.facing) * (math.PI / 2.0)
	p.visual_yaw = p.target_yaw

	story_button = Button{
        position = [2]f32{120.0, 150.0}, 
        text = "ENTER THE MAZE",
        font_size = 20.0,
        spacing = 2.0,
        text_color = rl.Color{224, 248, 208, 255},
        text_color_hover = rl.Color{52, 104, 86, 255},
        state = .ACTIVE,
    }

	start_button = Button{
        position = [2]f32{160.0, 150.0}, 
        text = "START",
        font_size = 20.0,
        spacing = 2.0,
        text_color = rl.Color{224, 248, 208, 255},
        text_color_hover = rl.Color{52, 104, 86, 255},
        state = .ACTIVE,
    }

	restart_button = Button{
        position = [2]f32{160.0, 150.0}, 
        text = "RESTART",
        font_size = 20.0,
        spacing = 2.0,
        text_color = rl.Color{224, 248, 208, 255},
        text_color_hover = rl.Color{52, 104, 86, 255},
        state = .ACTIVE,
    }

	hints_button = Button{
        position = [2]f32{140.0, 170.0}, 
        text = "SHOW HINTS",
        font_size = 20.0,
        spacing = 2.0,
        text_color = rl.Color{224, 248, 208, 255},
        text_color_hover = rl.Color{52, 104, 86, 255},
        state = .ACTIVE,
    }

	restart_hint_button = Button{
        position = [2]f32{160.0, 150.0}, 
        text = "RESTART",
        font_size = 20.0,
        spacing = 2.0,
        text_color = rl.Color{224, 248, 208, 255},
        text_color_hover = rl.Color{52, 104, 86, 255},
        state = .ACTIVE,
    }

	restart_button_win = Button{
        position = [2]f32{160.0, 150.0}, 
        text = "RESTART",
        font_size = 20.0,
        spacing = 2.0,
        text_color = rl.Color{224, 248, 208, 255},
        text_color_hover = rl.Color{52, 104, 86, 255},
        state = .ACTIVE,
    }

	mirror = Item {
			position = rl.Vector2{WIDTH + 3, 40},
			texture = rl.LoadTexture("assets/mirror.png"),
			rotation = 0.0,
			scale = 1.2,
			state = .FREE,
	}

	sword = Item {
			position = rl.Vector2{WIDTH + 6 + 32, 40},
			texture = rl.LoadTexture("assets/sword.png"),
			rotation = 0.0,
			scale = 1.4,
			state = .FREE,
	}

	items_frame = {
		Frame_Item{
			position = rl.Vector2{WIDTH + 5 , 50},
			texture = rl.LoadTexture("assets/item_frame.png"),
			rotation = 0.0,
			scale = 1.0,
		},
		Frame_Item{
			position = rl.Vector2{WIDTH + 10 + 32, 50},
			texture = rl.LoadTexture("assets/item_frame.png"),
			rotation = 0.0,
			scale = 1.0,
		},
	}

	player_icon = Player_Icon {
		position = rl.Vector2{WIDTH - 8, 70},
		textures = [5]rl.Texture2D{
			rl.LoadTexture("assets/egg-1.png"),
			rl.LoadTexture("assets/egg-2.png"),
			rl.LoadTexture("assets/egg-3.png"),
			rl.LoadTexture("assets/egg-4.png"),
			rl.LoadTexture("assets/egg-5.png"),
		},
		rotation = 0.0,
		scale = 3.0,
	}

	minimap = MiniMap {
		textures = 
		[7]rl.Texture2D{
			rl.LoadTexture("assets/wall_icon.png"),
			rl.LoadTexture("assets/floor_icon.png"),
			rl.LoadTexture("assets/player_icon.png"),
			rl.LoadTexture("assets/door_icon.png"),
			rl.LoadTexture("assets/waypoint_icon.png"),
			rl.LoadTexture("assets/enemy_icon.png"),
			rl.LoadTexture("assets/path_icon.png"),
		},
	}

	ui_main = Ui_Main{
		ui_container = rl.Rectangle{f32(WIDTH), 0, f32(WIDTH_UI), HEIGHT},
		font = font,
		minimap = minimap,
		player_icon = player_icon,
		items_frame = items_frame,
		mirror = mirror,
		sword = sword,
		story_button = story_button,
		start_button = start_button,
		restart_button = restart_button,
		show_hints = hints_button,
		restart_from_hint_button = restart_hint_button,
		restart_button_win = restart_button_win,
	}

	game = Game{
		maps = map_data,
		debug = true,
		tile_debug = false,
		view = rl.LoadRenderTexture(i32(WIDTH), i32(HEIGHT)), // game window
		player = p,
		shader = rl.LoadShader("assets/basic.vs", "assets/basic.fs"),
		ui = ui_main,
		state = .INIT,
		boss_duration = 3.0,
		background_music = rl.LoadMusicStream("assets/background.wav"),
		// steps_music = rl.LoadMusicStream("assets/footstep_stone_01.ogg"),
		pickup_music = rl.LoadMusicStream("assets/pickup.ogg"),
	}
	game.current_map_id = 0
	game.current_map = game.maps.data[game.current_map_id]

	camera = rl.Camera3D {
		position   = game.player.visual_pos,
		up         = {0, 1, 0},
		fovy       = 60.0,
		projection = .PERSPECTIVE,
	}
	game.camera = camera

	game.models["wall"] = load_and_make_model("assets/wall_v2_32x32-1.png", rl.Vector3{TILE_SIZE, TILE_SIZE, TILE_SIZE})
	game.models["floor"] = load_and_make_model("assets/floor_v2_32x32.png", rl.Vector3{TILE_SIZE, 0.01, TILE_SIZE})
	game.models["ceiling"] = load_and_make_model("assets/ceiling.png", rl.Vector3{TILE_SIZE, 0.01, TILE_SIZE})
	game.models["door"] = load_and_make_model("assets/wall_v2_32x32-2.png", rl.Vector3{TILE_SIZE, TILE_SIZE, TILE_SIZE})
	game.models["enemy"] = load_and_make_model("assets/medusa.png", rl.Vector3{TILE_SIZE, TILE_SIZE, 0.001})
	game.models["mirror"] = load_and_make_model("assets/mirror.png", rl.Vector3{TILE_SIZE, TILE_SIZE, 0.001})
	game.models["sword"] = load_and_make_model("assets/sword.png", rl.Vector3{TILE_SIZE, TILE_SIZE, 0.001})
	game.models["wall_int"] = load_and_make_model("assets/wall_v2_32x32-3.png", rl.Vector3{TILE_SIZE, TILE_SIZE, TILE_SIZE})

	// add game items
	append(&game.items, make_mirror())
	append(&game.items, make_sword())
	// defer delete(game.items)

	add_shader_to_model(&game)
	set_lighting(&game)
	update_shader_values(&game)

	enemy = Enemy {
		grid_pos = {5, 3},
		state = .PATROL,
		patrol_speed = 2.0,
		chase_speed = 5.0,
		detection_area = 96, // 3 tiles
	}
	enemy_grid_to_world(&enemy)

	boss = Boss {
		position = rl.Vector2{50, 50},
		texture = rl.LoadTexture("assets/minotaur_128x128-3.png"),
		state = .ALIVE,
		rotation = 0.0,
		scale = 1.5,
		hp = 100,
		heart_textures = [5]rl.Texture{
			rl.LoadTexture("assets/heart-1.png"),
			rl.LoadTexture("assets/heart-2.png"),
			rl.LoadTexture("assets/heart-3.png"),
			rl.LoadTexture("assets/heart-4.png"),
			rl.LoadTexture("assets/heart-5.png"),
		},
		hit_boxes = [3]rl.Rectangle{
			rl.Rectangle{80, 50, 140, 60},
			rl.Rectangle{80, 115, 140, 60},
			rl.Rectangle{80, 180, 140, 60},
		},
	}
	game.boss = boss

	// defer delete(waypoints_data)
	append(&waypoints_data, [2]i32{2, 2})
	append(&waypoints_data, [2]i32{12, 2})
	append(&waypoints_data, [2]i32{12, 12})
	append(&waypoints_data, [2]i32{2, 12})

	waypoint_id = 1
	enemy.path = waypoints_data
	enemy.waypoint_id = &waypoint_id

	rl.PlayMusicStream(game.background_music)
	rl.SetMusicVolume(game.background_music, 0.5)
	rl.PlayMusicStream(game.pickup_music)
	rl.SetMusicVolume(game.pickup_music, 0.5)
}

update :: proc() {

	dt = rl.GetFrameTime()

	if game.state == .BOSS {
		rl.UpdateMusicStream(game.background_music)
		game.boss_duration -= rl.GetFrameTime()
		// fmt.printfln("boss duration: %v", game.boss_duration)
		phase_result = update_fight(&game, &enemy)
		// fmt.printfln("phase result: %v", phase_result)
		draw_fight(game)
		if phase_result || game.boss_duration <= 0{
			restart(&game, &enemy)
			// game.state = .RUN
			game.boss_duration = 3.0 // initial value
			if game.state == .WON{
				game.state = .WON
			} else {
					game.state = .RUN
			}
			// fmt.printfln("after reset, boss duration: %v", game.boss_duration)
		}
	} else if game.state == .WON {
		update_button(&game.ui.restart_button_win)
			draw_won(game)
			if game.ui.restart_button_win.state == .PRESSED {
				game.state = .RUN
				// reset everything
				game.player.hp = 100
				game.player.grid_pos = {1, 1}
				restart(&game, &enemy)
			}
	} else if game.state == .HINT{
		update_button(&game.ui.restart_from_hint_button)
		draw_hints(game)
		if game.ui.restart_from_hint_button.state == .PRESSED {
			game.state = .RUN
			game.player.hp = 100
			game.player.grid_pos = {1, 1}
			restart(&game, &enemy)
		}
	} else if game.state == .INIT{
		rl.UpdateMusicStream(game.background_music)
		update_button(&game.ui.story_button)
		draw_init(game) // title screen
		if game.ui.story_button.state == .PRESSED{
			// fmt.printfln("story button pressed: %v", game.ui.story_button)
			game.state = .INTRO
		}
	} else if game.state == .INTRO{
		rl.UpdateMusicStream(game.background_music)
		update_button(&game.ui.start_button)
		draw_story(game) // intro story
		if game.ui.start_button.state == .PRESSED{
			// fmt.printfln("start button pressed: %v", game.ui.start_button)
			game.state = .RUN
		}
	} else if game.state == .END {
		update_button(&game.ui.restart_button)
		update_button(&game.ui.show_hints)
		draw_end(game)
		if game.ui.restart_button.state == .PRESSED{
			game.state = .RUN
			game.player.hp = 100
			game.player.grid_pos = {1, 1}
			restart(&game, &enemy)
		} else if game.ui.show_hints.state == .PRESSED{
			game.state = .HINT
		}
	} else if game.state == .RUN {
		// update game input
		rl.UpdateMusicStream(game.background_music)
		// fmt.printfln("in .RUN: player: %v", game.player)
		update_game(&game)
		update_enemy(&enemy, &game)
		update_collision(&game)

		// render game window
		rl.BeginTextureMode(game.view)
		rl.ClearBackground(BACKGROUND)
		rl.BeginMode3D(game.camera)
		draw_level(game)
		draw_enemy_world(enemy, game)
		draw_items(game, dt)
		rl.EndMode3D()
		rl.EndTextureMode()

		// render UI
		// rl.BeginDrawing()
		// rl.ClearBackground(BACKGROUND_UI)
		draw_ui(game, waypoints_data, enemy)
		rl.EndDrawing()
	}
}

shutdown :: proc() {
	rl.CloseWindow()
}

should_run :: proc() -> bool {
	when ODIN_OS != .JS {
		// Never run this proc in browser. It contains a 16 ms sleep on web!
		if rl.WindowShouldClose() {
			run = false
		}
	}
	return run
}

// In a web build, this is called when browser changes size. Remove the
// `rl.SetWindowSize` call if you don't want a resizable game.
parent_window_size_changed :: proc(w, h: int) {
	rl.SetWindowSize(c.int(w), c.int(h))
}