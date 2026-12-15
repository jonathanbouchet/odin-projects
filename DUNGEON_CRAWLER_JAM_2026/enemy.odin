package main

import "core:fmt"
import "core:math"
import "core:math/linalg"
import rl "vendor:raylib"
// import pg "../../../ODIN_REPO/external_packages/odin_pathgrid"

PatrolState :: enum {
    PATROL,
    SEARCH,
    ATTACK,
    DEAD,
}

WayPoints :: struct {
    data: [dynamic][2]i32
}

Enemy :: struct {
	grid_pos:   [2]i32,
    position:   rl.Vector3,
    state: PatrolState,
    patrol_speed:  f32,
    search_speed:  i32,
    target_pos: [2]i32,
    target_idx:    i32,
    has_reached_target: bool,
}

enemy_grid_to_world :: proc(enemy: ^Enemy) {
    x: f32 = (f32(enemy.grid_pos[0]) + 0.5) * TILE_SIZE
	y: f32 = (f32(enemy.grid_pos[1]) + 0.5) * TILE_SIZE
    enemy.position = rl.Vector3{x, TILE_SIZE/2, y}
}

find_closest_waypoint :: proc(enemy: Enemy, waypoints: [dynamic][2]i32) {
    enemy_grid_pos:= enemy.grid_pos
    for i in 0..<len(waypoints){
        waypoint_pos := waypoints[i]
        dist_sq := (waypoint_pos[0] - i32(enemy_grid_pos[0])) * (waypoint_pos[0] - i32(enemy_grid_pos[0])) +
            (waypoint_pos[1] - i32(enemy_grid_pos[1])) * (waypoint_pos[1] - i32(enemy_grid_pos[1]))
        // fmt.printfln("waypoint %v pos: %v, enemy_pos:%v, dist: %v", i, waypoint_pos, enemy_grid_pos, dist_sq)
    }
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

move_enemy :: proc(enemy: ^Enemy, target: [2]i32){
    dt := rl.GetFrameTime()
    lerp_speed : f32 = 1.0
    v1 := rl.Vector2{f32(enemy.grid_pos[0]), f32(enemy.grid_pos[1])}
    v2 := rl.Vector2{f32(target[0]), f32(target[1])}

    dir_x := (target[0] - enemy.grid_pos[0])
    dir_y := (target[1] - enemy.grid_pos[1])
    // current := rl.Vector2{f32(path[id^][0])*TILE_WIDTH, f32(path[id^][1])*TILE_WIDTH}
    // enemy_pos := rl.Vector2{f32(enemy.position[0])*TILE_WIDTH, f32(enemy.position[2])*TILE_WIDTH} //3D
    dist_squared := rl.Vector2Distance(v1, v2)

    enemy.position[0] += (f32(dir_x) / dist_squared) * enemy.patrol_speed * dt
    enemy.position[2] += (f32(dir_y) / dist_squared) * enemy.patrol_speed * dt
    fmt.printfln("enemy position :%v", enemy.position)
    // current_pos := rl.Vector2Lerp(v1, v2, lerp_speed)

    // current_pos := linalg.lerp(v1, v2, lerp_speed)
    // current_pos_world := rl.Vector3{current_pos[0], TILE_SIZE/2, current_pos[1]}
    // enemy.position = current_pos_world
}

update_enemy :: proc(enemy: ^Enemy, path: [dynamic][2]i32, id: ^i32) {
    current := rl.Vector2{f32(path[id^][0])*TILE_WIDTH, f32(path[id^][1])*TILE_WIDTH} // position of waypoint in 2D
    enemy_pos := rl.Vector2{f32(enemy.position[0])*TILE_WIDTH, f32(enemy.position[2])*TILE_WIDTH} //position of player in 3D
    dist_squared := rl.Vector2Distance(current, enemy_pos)
    // fmt.printfln("waypoint id %v: %v, enemy pos: %v, dist squared: %v", id, current, enemy_pos, dist_squared)

    if dist_squared > 25 {
        fmt.printfln("moving to waypoint %v, distance: %v, current: %v, player: %v", id^, dist_squared, current, enemy_pos)
        move_enemy(enemy, path[id^])
    }
    else {
        // enemy has reached the current waypoint in the path, go to the next one
        fmt.printfln("current waypoint id: %v, reached at distance: %v", id^, dist_squared)
        if id^ > i32(len(path)){
            id^ = 0
        } else {
            id^ += 1
        }
    }
}

move_enemy2 :: proc(enemy: ^Enemy, target: [2]i32, dt: f32) -> bool {
    // Convert waypoint tile coordinates to world-space X/Z.
    target_x := (f32(target[0]) + 0.5) * TILE_WIDTH
    target_z := (f32(target[1]) + 0.5) * TILE_WIDTH

    dx := target_x - enemy.position[0]
    dz := target_z - enemy.position[2]
    distance := math.sqrt(dx*dx + dz*dz)
    fmt.printfln("distance: %v", distance)

    step := enemy.patrol_speed * dt

    if distance <= step || distance < 10 {
        enemy.position[0] = target_x
        enemy.position[2] = target_z
        return true // Reached this waypoint
    }

    enemy.position[0] += (dx / distance) * step
    enemy.position[2] += (dz / distance) * step
    return false
}

update_enemy2 :: proc(enemy: ^Enemy, path: [dynamic][2]i32, id: ^i32) {
    if len(path) == 0 {
        return
    }

    dt := rl.GetFrameTime()
    reached := move_enemy2(enemy, path[id^], dt)

    if reached {
        id^ += 1
        if id^ >= i32(len(path)) {
            id^ = 0
        }
    }
}

draw_enemy :: proc(enemy: Enemy, game: Game) {
    pos := grid_to_world({enemy.grid_pos[0], enemy.grid_pos[1]}, 0)
    enemy_pos := rl.Vector3{pos.x, TILE_SIZE / 2.0, pos.z}
    rl.DrawModelEx(game.models["enemy"], enemy_pos, rl.Vector3{0, 1, 0}, 0.0, 1.0, rl.RAYWHITE)
}

draw_enemy_world :: proc(enemy: Enemy, game: Game) {
    // fmt.printfln("enemy world pos: %v", enemy.position)
    rl.DrawModelEx(game.models["enemy"], enemy.position, rl.Vector3{0, 1, 0}, 0.0, 1.0, rl.RAYWHITE)
}