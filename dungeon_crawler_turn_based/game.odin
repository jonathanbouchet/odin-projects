package main

import "core:fmt"
import "core:math"
import "core:math/linalg"
import rl "vendor:raylib"

Dungeon_Data :: [MAP_W][MAP_H]int

Map_Data :: struct {
    data: [dynamic][MAP_W][MAP_H]int,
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
    lighting: Lighting,
    camera: rl.Camera3D,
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
        game.player.facing = 2
        game.player.target_yaw -= math.PI
        //game.player.grid_pos = {1, 1}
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
    move_dir := [2]int{0, 0}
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

draw_level :: proc(game: Game) {
    for z in 0 ..< len(game.current_map) {
        for x in 0 ..< len(game.current_map[0]) {
            world_pos := grid_to_world({x, z}, 0)
            world_pos_ceiling := grid_to_world({x, z}, 1)
            if game.current_map[z][x] == 1 {
                wall_pos := rl.Vector3{world_pos.x, TILE_SIZE / 2.0, world_pos.z}
                rl.DrawModelEx(game.models["wall"], wall_pos, rl.Vector3{0, 1, 0}, 0.0, 1.0, rl.RAYWHITE)
                if game.tile_debug{
                    rl.DrawCubeWires(wall_pos, TILE_SIZE, TILE_SIZE, TILE_SIZE, rl.RED)
                }
            } else if game.current_map[z][x] == 2 {
                door_pos := rl.Vector3{world_pos.x, TILE_SIZE / 2.0, world_pos.z}
                rl.DrawModelEx(game.models["door"], door_pos, rl.Vector3{0, 1, 0}, 0.0, 1.0, rl.RAYWHITE)
            } else {
                rl.DrawModelEx(game.models["ceiling_1"], world_pos_ceiling, rl.Vector3{1, 0, 0}, 0.0, 1.0, rl.RAYWHITE)
                rl.DrawModelEx(game.models["floor"], world_pos, rl.Vector3{1, 0, 0}, 0.0, 1.0, rl.RAYWHITE)
            }
        }
    }
}

defer_delete :: proc(game: Game) {
    // cleanup when the game closes
    defer delete(game.models)
    defer delete(game.ui.buttons)
	defer rl.UnloadShader(game.shader)
	defer rl.UnloadModel(game.models["wall"])
	defer rl.UnloadModel(game.models["floor"])
	defer rl.UnloadModel(game.models["ceiling_1"])
    defer rl.UnloadModel(game.models["door"])
    for icon in game.ui.minimap.textures {
        defer rl.UnloadTexture(icon)
    }
    for &b in game.ui.buttons {
        b_textures := b.textures
        fmt.printfln("textures: %v", b_textures)
			for t in b_textures{
                defer rl.UnloadTexture(t)
            }
		}
	defer rl.UnloadTexture(game.models["wall"].materials[0].maps[rl.MaterialMapIndex.ALBEDO].texture)
	defer rl.UnloadTexture(game.models["floor"].materials[0].maps[rl.MaterialMapIndex.ALBEDO].texture)
	defer rl.UnloadTexture(game.models["ceiling_1"].materials[0].maps[rl.MaterialMapIndex.ALBEDO].texture)
    defer rl.UnloadTexture(game.models["door"].materials[0].maps[rl.MaterialMapIndex.ALBEDO].texture)
	defer rl.UnloadFont(game.ui.font)
}
