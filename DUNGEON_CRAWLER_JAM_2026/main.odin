package main

import "core:encoding/json"
import "core:os"
import "core:mem"
import "core:fmt"
import "core:strings"
import "core:math"
import rl "vendor:raylib"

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

draw_debug :: proc(game: Game, enemy: Enemy) {
    /*
    various "debug" utils:
    - draw the FPS number
    - draw lines, h and v, representing the mid-screen
    */
	// current_map_str := strings.clone_to_cstring(fmt.tprintf("MAP: %v", game.current_map_id))
    // defer delete(current_map_str)
	fps_str := strings.clone_to_cstring(fmt.tprintf("FPS: %v", rl.GetFPS()))
    defer delete(fps_str)
	player_pos_str := strings.clone_to_cstring(fmt.tprintf("[%v, %v], FACING: %v", game.player.grid_pos[0], game.player.grid_pos[1], game.player.facing))
    defer delete(player_pos_str)
	enemy_target_idx_str := strings.clone_to_cstring(fmt.tprintf("enemy state: %v", enemy.state))
	defer delete(enemy_target_idx_str)
	player_colliding_str := strings.clone_to_cstring(fmt.tprintf("is colliding: %v with %v", game.player.is_colliding, game.player.collider_name))
	defer delete(player_colliding_str)
	rl.DrawText(fps_str, 0, 0, 10, CROSSHAIR)
	rl.DrawText(player_pos_str, 0, 10, 10, CROSSHAIR)
	rl.DrawText(enemy_target_idx_str, 0, 20, 10, CROSSHAIR)
	rl.DrawText(player_colliding_str, 0, 30, 10, CROSSHAIR)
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
	rl.InitWindow(WIDTH_FULL, HEIGHT_FULL, "dungeon crawler jam 2026: ThEGGeus")
	defer rl.CloseWindow()
	rl.SetTargetFPS(60)

	map_data: Map_Data
    data, success := os.read_entire_file("maps_20x20.json", context.temp_allocator)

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
		grid_pos   = {1, 10},
		facing     = 0, // facing north
		eye_height = TILE_SIZE / 2,
		hp = 100,
		mp = 10,
	}
	p.visual_pos = grid_to_world(p.grid_pos, p.eye_height)
	p.target_yaw = f32(p.facing) * (math.PI / 2.0)
	p.visual_yaw = p.target_yaw

	ui_main: Ui_Main = {
		ui_container = rl.Rectangle{f32(WIDTH), 0, f32(WIDTH_UI), HEIGHT},
		font = rl.LoadFontEx("assets/fonts/Greek-Freak.ttf", 64, nil, 0),
		minimap = MiniMap {
			textures = 
			[7]rl.Texture2D{
				rl.LoadTexture("assets/textures/wall_icon.png"),
				rl.LoadTexture("assets/textures/floor_icon.png"),
				rl.LoadTexture("assets/textures/player_icon.png"),
				rl.LoadTexture("assets/textures/door_icon.png"),
				rl.LoadTexture("assets/textures/waypoint_icon.png"),
				rl.LoadTexture("assets/textures/enemy_icon.png"),
				rl.LoadTexture("assets/textures/path_icon.png"),
			},
		},
		player_icon = Player_Icon {
			position = rl.Vector2{WIDTH - 8, 70},
			textures = [5]rl.Texture2D{
				rl.LoadTexture("assets/textures/egg-1.png"),
				rl.LoadTexture("assets/textures/egg-2.png"),
				rl.LoadTexture("assets/textures/egg-3.png"),
				rl.LoadTexture("assets/textures/egg-4.png"),
				rl.LoadTexture("assets/textures/egg-5.png"),
			},
			rotation = 0.0,
			scale = 3.0,
		},
		items_frame = [2]Frame_Item{
			Frame_Item{
				position = rl.Vector2{WIDTH + 5 , 50},
				texture = rl.LoadTexture("assets/textures/item_frame.png"),
				rotation = 0.0,
				scale = 1.0,
			},
			Frame_Item{
				position = rl.Vector2{WIDTH + 10 + 32, 50},
				texture = rl.LoadTexture("assets/textures/item_frame.png"),
				rotation = 0.0,
				scale = 1.0,
			},
		},
		mirror = Item {
			position = rl.Vector2{WIDTH + 3, 40},
			texture = rl.LoadTexture("assets/textures/mirror.png"),
			rotation = 0.0,
			scale = 1.2,
			state = .FREE,
		},
		sword = Item {
			position = rl.Vector2{WIDTH + 6 + 32, 40},
			texture = rl.LoadTexture("assets/textures/sword.png"),
			rotation = 0.0,
			scale = 1.4,
			state = .FREE,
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
		state = .INIT,
		boss_duration = 5.0,
	}
	
	game.current_map_id = 0
	game.current_map = game.maps.data[game.current_map_id]

	camera := rl.Camera3D {
		position   = game.player.visual_pos,
		up         = {0, 1, 0},
		fovy       = 60.0,
		projection = .PERSPECTIVE,
	}
	game.camera = camera

	game.models["wall"] = load_and_make_model("assets/textures/wall_v2_32x32-1.png", rl.Vector3{TILE_SIZE, TILE_SIZE, TILE_SIZE})
	game.models["floor"] = load_and_make_model("assets/textures/floor_v2_32x32.png", rl.Vector3{TILE_SIZE, 0.01, TILE_SIZE})
	game.models["ceiling"] = load_and_make_model("assets/textures/ceiling.png", rl.Vector3{TILE_SIZE, 0.01, TILE_SIZE})
	game.models["door"] = load_and_make_model("assets/textures/wall_v2_32x32-2.png", rl.Vector3{TILE_SIZE, TILE_SIZE, TILE_SIZE})
	game.models["enemy"] = load_and_make_model("assets/textures/medusa.png", rl.Vector3{TILE_SIZE, TILE_SIZE, 0.001})
	game.models["mirror"] = load_and_make_model("assets/textures/mirror.png", rl.Vector3{TILE_SIZE, TILE_SIZE, 0.001})
	game.models["sword"] = load_and_make_model("assets/textures/sword.png", rl.Vector3{TILE_SIZE, TILE_SIZE, 0.001})
	game.models["wall_int"] = load_and_make_model("assets/textures/wall_v2_32x32-3.png", rl.Vector3{TILE_SIZE, TILE_SIZE, TILE_SIZE})

	// add game items
	append(&game.items, make_mirror())
	append(&game.items, make_sword())

	defer delete(game.items)

	add_shader_to_model(&game)
	set_lighting(&game)
	update_shader_values(&game)

	// enemy: testing
	enemy := Enemy {
		grid_pos = {5, 3},
		state = .PATROL,
		patrol_speed = 2.0,
		chase_speed = 5.0,
		detection_area = 96, // 3 tiles
	}
	enemy_grid_to_world(&enemy)

	boss := Boss {
		position = rl.Vector2{50, 50},
		texture = rl.LoadTexture("assets/textures/minotaur_128x128-3.png"),
		state = .ALIVE,
		rotation = 0.0,
		scale = 1.5,
		hp = 100,
		heart_textures = [5]rl.Texture{
			rl.LoadTexture("assets/textures/heart-1.png"),
			rl.LoadTexture("assets/textures/heart-2.png"),
			rl.LoadTexture("assets/textures/heart-3.png"),
			rl.LoadTexture("assets/textures/heart-4.png"),
			rl.LoadTexture("assets/textures/heart-5.png"),
		},
		hit_boxes = [3]rl.Rectangle{
			rl.Rectangle{80, 50, 140, 60},
			rl.Rectangle{80, 115, 140, 60},
			rl.Rectangle{80, 180, 140, 60},
		},
	}
	game.boss = boss

	waypoints_data: [dynamic][2]i32
	defer delete(waypoints_data)
	append(&waypoints_data, [2]i32{2, 2})
	append(&waypoints_data, [2]i32{12, 2})
	append(&waypoints_data, [2]i32{12, 12})
	append(&waypoints_data, [2]i32{2, 12})

	// astar test with 1 way point
    test_idx :i32 = 2
    current := enemy.grid_pos
    target := waypoints_data[test_idx]

    tmp_path: [dynamic][2]i32 = find_path(target=target, current=current)
	defer delete(tmp_path)

	x, y: f32
	// for p in tmp_path {
	// 	x = (f32(p[0])) * TILE_WIDTH
	// 	y = (f32(p[1])) * TILE_WIDTH
	// 	fmt.printfln("path grid position: %v, screen position: %v, %v", p, x, y)
	// }
	for p in waypoints_data {
		x = (f32(p[0])) * TILE_WIDTH
		y = (f32(p[1])) * TILE_WIDTH
		fmt.printfln("path grid position: %v, screen position: %v, %v", p, x, y)
	}

	waypoint_id: i32 = 1
	enemy.path = waypoints_data
	enemy.waypoint_id = &waypoint_id

	start_button := Button{
        position = [2]f32{120.0, 150.0}, 
        text = "ENTER THE MAZE",
        font_size = 20.0,
        spacing = 2.0,
        text_color = rl.Color{224, 248, 208, 255},
        text_color_hover = rl.Color{52, 104, 86, 255},
        state = .ACTIVE,
    }
	game.ui.start_button = start_button

	restart_button := Button{
        position = [2]f32{160.0, 150.0}, 
        text = "RESTART",
        font_size = 20.0,
        spacing = 2.0,
        text_color = rl.Color{224, 248, 208, 255},
        text_color_hover = rl.Color{52, 104, 86, 255},
        state = .ACTIVE,
    }
	game.ui.restart_button = restart_button

	hints_button := Button{
        position = [2]f32{140.0, 170.0}, 
        text = "SHOW HINTS",
        font_size = 20.0,
        spacing = 2.0,
        text_color = rl.Color{224, 248, 208, 255},
        text_color_hover = rl.Color{52, 104, 86, 255},
        state = .ACTIVE,
    }
	game.ui.show_hints = hints_button

	restart_hint_button := Button{
        position = [2]f32{160.0, 150.0}, 
        text = "RESTART",
        font_size = 20.0,
        spacing = 2.0,
        text_color = rl.Color{224, 248, 208, 255},
        text_color_hover = rl.Color{52, 104, 86, 255},
        state = .ACTIVE,
    }
	game.ui.restart_from_hint_button = restart_hint_button

	restart_button_win := Button{
        position = [2]f32{160.0, 150.0}, 
        text = "RESTART",
        font_size = 20.0,
        spacing = 2.0,
        text_color = rl.Color{224, 248, 208, 255},
        text_color_hover = rl.Color{52, 104, 86, 255},
        state = .ACTIVE,
    }
	game.ui.restart_button_win = restart_button_win

	for !rl.WindowShouldClose() {

		update_button(&game.ui.start_button)
		update_button(&game.ui.restart_button)
		update_button(&game.ui.show_hints)
		update_button(&game.ui.restart_from_hint_button)
		update_button(&game.ui.restart_button_win)
		// update_fight(&game, &enemy)

		if game.state == .BOSS {
			game.boss_duration -= rl.GetFrameTime()
			if game.boss_duration  >= 0 {
				update_fight(&game, &enemy)
				draw_fight(game)
			} else {
				restart(&game, &enemy)
				game.state = .RUN
				game.boss_duration = 5.0 // initial value
			}
		} else if game.state == .WON {
				draw_won(game)
				if game.ui.restart_button_win.state == .PRESSED {
					game.state = .RUN
					// reset everything
					game.player.hp = 100
					game.player.grid_pos = {1, 1}
					restart(&game, &enemy)
					// game.ui.mirror.state = .FREE
					// game.ui.sword.state = .FREE
					// {
					// 	if len(game.items) == 0{
					// 		append(&game.items, make_mirror())
					// 		append(&game.items, make_sword())
					// 	} else if len(game.items) == 1{
					// 		if game.items[0].name =="mirror"{
					// 			append(&game.items, make_sword())
					// 		} else {
					// 			append(&game.items, make_mirror())
					// 		}
					// 	}
					// }
					// enemy.grid_pos = {1, 10} // TO DO: randomize
					// enemy_grid_to_world(&enemy)
					// enemy.state = .PATROL
					// game.ui.start_button.state = .ACTIVE
					// game.ui.restart_button.state = .ACTIVE
					// game.ui.show_hints.state = .ACTIVE
					// game.ui.restart_from_hint_button.state = .ACTIVE
					// game.ui.restart_button_win.state = .ACTIVE
				}
		} else if game.state == .HINT{
			draw_hints(game)
			if game.ui.restart_from_hint_button.state == .PRESSED {
				game.state = .RUN
				// reset everything
				game.player.hp = 100
				game.player.grid_pos = {1, 1}
				restart(&game, &enemy)
				// game.ui.mirror.state = .FREE
				// game.ui.sword.state = .FREE
				// {
				// 	if len(game.items) == 0{
				// 		append(&game.items, make_mirror())
				// 		append(&game.items, make_sword())
				// 	} else if len(game.items) == 1{
				// 		if game.items[0].name =="mirror"{
				// 			append(&game.items, make_sword())
				// 		} else {
				// 			append(&game.items, make_mirror())
				// 		}
				// 	}
				// }
				// enemy.grid_pos = {1, 10} // TO DO: randomize
				// enemy_grid_to_world(&enemy)
				// enemy.state = .PATROL
				// game.ui.start_button.state = .ACTIVE
				// game.ui.restart_button.state = .ACTIVE
				// game.ui.show_hints.state = .ACTIVE
				// game.ui.restart_from_hint_button.state = .ACTIVE
                // game.ui.restart_button_win.state = .ACTIVE
			}
		} else if game.state == .INIT{
			draw_init(game)
			if game.ui.start_button.state == .PRESSED{
				game.state = .RUN
			}
		} else if game.state == .END {
			draw_end(game)
			if game.ui.restart_button.state == .PRESSED{
				game.state = .RUN
				// reset everything
				game.player.hp = 100
				game.player.grid_pos = {1, 1}
				restart(&game, &enemy)

				// game.ui.mirror.state = .FREE
				// game.ui.sword.state = .FREE
				// {
				// 	if len(game.items) == 0{
				// 		append(&game.items, make_mirror())
				// 		append(&game.items, make_sword())
				// 	} else if len(game.items) == 1{
				// 		if game.items[0].name =="mirror"{
				// 			append(&game.items, make_sword())
				// 		} else {
				// 			append(&game.items, make_mirror())
				// 		}
				// 	}
				// }
				// enemy.grid_pos = {1, 10} // TO DO: randomize
				// enemy_grid_to_world(&enemy)
				// enemy.state = .PATROL
				// game.ui.start_button.state = .ACTIVE
				// game.ui.restart_button.state = .ACTIVE
				// game.ui.show_hints.state = .ACTIVE
				// game.ui.restart_from_hint_button.state = .ACTIVE
                // game.ui.restart_button_win.state = .ACTIVE
			} else if game.ui.show_hints.state == .PRESSED{
				game.state = .HINT
			}
		} else if game.state == .RUN {
			// update game input
			update_game(&game)
			update_enemy(&enemy, &game)
			update_collision(&game)

			// render game window
			rl.BeginTextureMode(game.view)
			rl.ClearBackground(BACKGROUND)
			rl.BeginMode3D(game.camera)
			draw_level(game)
			draw_enemy_world(enemy, game)
			draw_items(game)
			rl.EndMode3D()
			rl.EndTextureMode()

			// render UI
			rl.BeginDrawing()
			rl.ClearBackground(BACKGROUND_UI)
			draw_ui(game, waypoints_data, enemy, tmp_path)
			if game.debug {
				draw_debug(game, enemy)
			}
			rl.EndDrawing()
		}
	}
	defer_delete(game)
}
