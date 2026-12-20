package main

import "core:fmt"
import "core:math"
import rl "vendor:raylib"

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

find_path :: proc(target: [2]i32, current: [2]i32) -> [dynamic][2]i32{
    astar: AStar_Grid
	astar_grid_init(&astar)
	defer astar_grid_destroy(&astar)

    fmt.println(typeid_of(type_of(astar)))

    // Set the region to 12x12 for example. (Using a min and max vector allows it to support offset coordinates.)
    astar.region.min = {0, 0}
    astar.region.max = {11, 11}

    // `astar_grid_clear` clears out any and all blocked/added-cost points in the grid.
	astar_grid_clear(&astar)

    // `astar_block` sets points on the grid as impassable.
    astar_block(&astar, {6,5})
    astar_block(&astar, {7,5})
    astar_block(&astar, {8,5})
    astar_block(&astar, {6,6})
    astar_block(&astar, {7,6})
    astar_block(&astar, {8,6})
	// `astar_set_cost` can be used to add an additional cost value to a point, making it a less desirable point to visit.
    // pg.astar_set_cost(&astar, {2,0}, 3.)
    // pg.astar_set_cost(&astar, {1,1}, 1.)
    // pg.astar_set_cost(&astar, {3,1}, 100.)

    // `astar_get_path` gets you the set of points that A* calculates as the best path from your start point to your end point.
	// The result of `get_path` is just an array of `[2]i32`s. The second return value will return false if no path could be found.
	//
	// NOTE: By default, `get_path` allocates memory using `context.allocator`. You can pass your own allocator as an argument to change this.
	// This allocator is only used for the output slice, and not for anything internal to the pathfinding algorithm.
	path, ok := astar_get_path(&astar, {current[0], current[1]}, {target[0], target[1]})
    	defer delete(path)

    fmt.printfln("path:%v, ok:%v", path, ok)

    tmp: [dynamic][2]i32

    if ok {
		for p,i in path {
			fmt.printfln("%v: %v", i, p)
            append(&tmp, [2]i32{p[0], p[1]})
		}
	}
    return tmp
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
    start_pos := rl.Vector3{enemy.position[0], 0.0 ,enemy.position[2]}
    end_pos := rl.Vector3{enemy.position[0], 0.01 ,enemy.position[2]}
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