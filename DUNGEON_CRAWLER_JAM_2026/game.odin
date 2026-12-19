package main

import "core:fmt"
import "core:strings"
import "core:math"
import "core:math/linalg"
import rl "vendor:raylib"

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
    // handling level switching: test
    if rl.IsKeyPressed(.SPACE) && game.player.next_tile == 2{
        if game.current_map_id == 0{
            game.current_map_id = 1
        } else {
            game.current_map_id = 0
        }
        game.current_map = game.maps.data[game.current_map_id]
        current_door := find_door_tile(game.current_map)
        fmt.printfln("current door location: %v", current_door)
        game.player.grid_pos = {current_door[1], current_door[0]}
        // game.player.facing = 2
        // game.player.target_yaw -= math.PI

        // need to spawn at the position of the door of the previous level 
        // + 1 tile in the forward direction
        // this is assuming there's only 1 door / level
    }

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
            fmt.printfln("collision between player bb %v and %v bb %v", player_bb, item.name, item.bounding_box)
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

draw_items :: proc(game: Game) {
    for item in game.items {
        rl.DrawModelEx(game.models[item.name], item.world_pos, rl.Vector3{0, 1, 0}, 0.0, 0.75, rl.RAYWHITE)
        center := (item.bounding_box.max + item.bounding_box.min) / 2
        rl.DrawCubeWiresV(center, rl.Vector3{1.0, 1.0, 1.0}, rl.PINK)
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