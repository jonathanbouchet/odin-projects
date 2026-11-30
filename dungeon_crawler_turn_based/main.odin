package main

import "core:encoding/json"
import "core:os"
import "core:mem"
import "core:fmt"
import "core:strings"
import "core:math"
import "core:math/linalg"
import rl "vendor:raylib"
import imgui "../../../ODIN_REPO/external_packages/odin-imgui-main"
import rlimgui "../../../ODIN_REPO/external_packages/backend/rlimgui"

TILE_SIZE :: 1.0
MAP_W :: 10
MAP_H :: 10
MOVE_SPEED :: 8.0 // Interpolation speed for movement
TURN_SPEED :: 8.0 // Interpolation speed for rotation
BACKGROUND :: rl.Color{20, 20, 20, 255}
BACKGROUND_UI :: rl.Color{46, 34, 47, 255}
OUTLINE_UI :: rl.Color{0, 0, 0, 100}
CROSSHAIR :: rl.Color{57, 255, 20, 255}
WIDTH :: 640
HEIGHT :: 400
WIDTH_UI :: 160
WIDTH_FULL :: 800
HEIGHT_FULL:: 400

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

// Cardinal directions: 0 = North (-Z), 1 = East (+X), 2 = South (+Z), 3 = West (-X)
DIR_VECTORS := [4][2]int {
	{0, -1}, // North
	{1, 0}, // East
	{0, 1}, // South
	{-1, 0}, // West
}

is_walkable :: proc(game: Game, x, z: int) -> bool {
	if z < 0 || z >= len(game.current_map) || x < 0 || x >= len(game.current_map[0]) {
		return false
	}
	return game.current_map[z][x] == 0
}

get_tile_id :: proc(game: Game, x, z: int) -> i32 {
	return i32(game.current_map[z][x])
}

grid_to_world :: proc(grid_pos: [2]int, y: f32) -> rl.Vector3 {
	return {f32(grid_pos.x) * TILE_SIZE, y, f32(grid_pos.y) * TILE_SIZE}
}

draw_debug :: proc(game: Game) {
    /*
    various "debug" utils:
    - draw the FPS number
    - draw lines, h and v, representing the mid-screen
    */
	// button_str := strings.clone_to_cstring(fmt.tprintf("BUTTON: %v", b.state))
    // defer delete(button_str)
	current_map_str := strings.clone_to_cstring(fmt.tprintf("MAP: %v", game.current_map_id))
    defer delete(current_map_str)
	player_pos_str := strings.clone_to_cstring(fmt.tprintf("[%v, %v], NEXT TILE ID %v", game.player.grid_pos[0], game.player.grid_pos[1], game.player.next_tile))
    defer delete(player_pos_str)
    rl.DrawFPS(0, 0)
	rl.DrawText(current_map_str, 0, 20, 20, CROSSHAIR)
	rl.DrawText(player_pos_str, 0, 40, 20, CROSSHAIR)
	// rl.DrawText(button_str, 0, 60, 20, CROSSHAIR)
    rl.DrawLineV(rl.Vector2{0, HEIGHT_FULL/2}, {WIDTH, HEIGHT_FULL/2}, CROSSHAIR)
    rl.DrawLineV(rl.Vector2{WIDTH/2, 0}, {WIDTH/2, HEIGHT}, CROSSHAIR)
}

main :: proc() {
	// entry point
    tracking: mem.Tracking_Allocator
    mem.tracking_allocator_init(&tracking, context.allocator)
    context.allocator = mem.tracking_allocator(&tracking)

    defer {
        fmt.println("Memory statistics:")
        fmt.printfln("  Current:   %d bytes", tracking.current_memory_allocated)
        fmt.printfln("  Peak:      %d bytes", tracking.peak_memory_allocated)
        fmt.printfln("  Allocated: %d bytes total", tracking.total_memory_allocated)
        fmt.printfln("  Freed:     %d bytes total", tracking.total_memory_freed)
        fmt.printfln("  Allocations: %d", tracking.total_allocation_count)
        fmt.printfln("  Frees:       %d", tracking.total_free_count)

        if len(tracking.allocation_map) > 0 {
            fmt.eprintf("\nUnfreed allocations: %d\n", len(tracking.allocation_map))

            for _, entry in tracking.allocation_map {
                fmt.eprintf(
                    "  %d bytes allocated at %v\n",
                    entry.size,
                    entry.location,
                )
            }
        }

        if len(tracking.bad_free_array) > 0 {
            fmt.eprintf(
                "\nIncorrect frees: %d\n",
                len(tracking.bad_free_array),
            )

            for entry in tracking.bad_free_array {
                fmt.eprintf(
                    "  %p freed at %v\n",
                    entry.memory,
                    entry.location,
                )
            }
        }

        mem.tracking_allocator_destroy(&tracking)
    }

	rl.SetConfigFlags({.MSAA_4X_HINT, .VSYNC_HINT, .WINDOW_HIGHDPI})
	rl.InitWindow(WIDTH_FULL, HEIGHT_FULL, "dungeon crwaler")
	defer rl.CloseWindow()
	rl.SetTargetFPS(60)

	map_data: Map_Data
    data, success := os.read_entire_file("maps_10x10.json", context.temp_allocator)

    if success != nil {
		fmt.println("Failed to read file.")
		return
	} 
    fmt.println("File read successfully")
    err := json.unmarshal(data, &map_data)
    if err != nil {
        fmt.printf("JSON Parsing Error: %v\n", err)
        return
    }
    fmt.println("Map Data:", map_data)
    fmt.printfln("1st Map : %v", map_data.data[0])
    fmt.println(typeid_of(type_of(map_data.data[0])))
	defer delete(map_data.data)

	p := Player {
		grid_pos   = {1, 1},
		facing     = 1, // Facing East
		eye_height = TILE_SIZE / 2,
		hp = 100,
		mp = 10,
	}
	p.visual_pos = grid_to_world(p.grid_pos, p.eye_height)
	p.target_yaw = f32(p.facing) * (math.PI / 2.0)
	p.visual_yaw = p.target_yaw

	ui_main: Ui_Main = {
		ui_container = rl.Rectangle{f32(WIDTH), 0, f32(WIDTH_UI), HEIGHT},
		font = rl.LoadFontEx("assets/fonts/pixantiqua.ttf", 48, nil, 0),
		minimap = MiniMap {
			textures = 
			[4]rl.Texture2D{
				rl.LoadTexture("assets/textures/floor_icon.png"),
				rl.LoadTexture("assets/textures/wall_icon.png"),
				rl.LoadTexture("assets/textures/door_icon.png"),
				rl.LoadTexture("assets/textures/player_icon.png"),
			},
		},
	}

	game:= Game{
		maps = map_data,
		debug = true,
		tile_debug = false,
		view = rl.LoadRenderTexture(i32(WIDTH), i32(HEIGHT)), // game window
		player = p,
		shader = rl.LoadShader("assets/shaders/basic.vs", "assets/shaders/basic.fs"),
		ui = ui_main,
	}
	game.current_map_id = 0
	game.current_map = game.maps.data[game.current_map_id]

	button := Button{
		position = rl.Vector2{WIDTH + 10, 20},
		textures = [2]rl.Texture2D{
			rl.LoadTexture("assets/textures/Button_Blue.png"), 
			rl.LoadTexture("assets/textures/Button_Blue_Pressed.png"),
		},
		rotation = 0,
		scale = 1.0,
		state = .ACTIVE,
	}

	append(&game.ui.buttons, button)

	camera := rl.Camera3D {
		position   = game.player.visual_pos,
		up         = {0, 1, 0},
		fovy       = 60.0,
		projection = .PERSPECTIVE,
	}

	game.models["wall"] = load_and_make_model("assets/textures/wall_64x64_door-1.png", rl.Vector3{TILE_SIZE, TILE_SIZE, TILE_SIZE})
	game.models["floor"] = load_and_make_model("assets/textures/floor_64x64.png", rl.Vector3{TILE_SIZE, 0.01, TILE_SIZE})
	game.models["ceiling_1"] = load_and_make_model("assets/textures/ceiling_64x64_transparent.png", rl.Vector3{TILE_SIZE, 0.01, TILE_SIZE})
	game.models["door"] = load_and_make_model("assets/textures/wall_64x64_door-2.png", rl.Vector3{TILE_SIZE, TILE_SIZE, TILE_SIZE})

	add_shader_to_model(&game)
	set_lighting(&game)
	update_shader_values(&game)

	imgui.CreateContext(nil)
	defer imgui.DestroyContext(nil)

    // Initialize ImGui Backend
    rlimgui.init()
    defer rlimgui.shutdown()

	for !rl.WindowShouldClose() {
		dt := rl.GetFrameTime()

		// call imgui
		imgui_display(&game)
		update_shader_values(&game)

		// handling level switching: test
		if rl.IsKeyPressed(.SPACE) && game.player.next_tile == 2{
			if game.current_map_id == 0{
				game.current_map_id = 1
			} else {
				game.current_map_id = 0
			}
			game.current_map = game.maps.data[game.current_map_id]
			game.player.grid_pos = {1, 1}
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
			if is_walkable(game, next_x, next_z) {
				game.player.grid_pos = {next_x, next_z}
			}
			// get next tile_id
			game.player.next_tile = get_tile_id(game, next_x, next_z)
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
		camera.position = game.player.visual_pos
		camera.target = game.player.visual_pos + look_dir

		// ui button update
		for &b in game.ui.buttons {
			update_button(&b)
		}

		// for i:= 0 ;i < len(game.ui.buttons) ; i +=1 {
		// 	update_button(&game.ui.buttons[i])
		// }

		// shaders update
		// light_direction = game.player.visual_pos
		// update_shader_values(
        //     &light_direction, &light_color, &ambient_color,
        //     int(light_direction_loc), int(light_color_loc), int(ambient_color_loc), 
        //     shader)

		// render game window
        rl.BeginTextureMode(game.view)
		rl.ClearBackground(BACKGROUND)
		rl.BeginMode3D(camera)
		draw_level(game)
		rl.EndMode3D()
		rl.EndTextureMode()

		// render UI
		rl.BeginDrawing()
        rl.ClearBackground(BACKGROUND_UI)
		draw_ui(game)
		imgui.Render()
		rlimgui.render_draw_data(imgui.GetDrawData())

		rl.EndDrawing()
	}
	defer_delete(game)
}
