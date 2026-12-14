package main

import "core:fmt"
import "core:math/rand"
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
	grid_pos:    [2]i32,
    state: PatrolState,
    patrol_speed: i32,
    search_speed: i32,
    target_pos: [2]i32,
    target_idx: i32,
    has_reached_target: bool
}

/*
def move(self, dt: float, target_pos: pr.Vector2) -> None:
        current_pos = self.position
        lerp_speed = 0.04  # 0.020

        current_pos = pr.vector2_lerp(current_pos, target_pos, lerp_speed)
        self.position = current_pos
*/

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

    fmt.println(path)
    fmt.println(ok)

    tmp: [dynamic][2]i32

    if ok {
		for p,i in path {
			fmt.printf("{}: {}", i, p)
            append(&tmp, [2]i32{p[0], p[1]})
		}
	}
    return tmp
}

update_enemy :: proc(enemy: ^Enemy, wayPoints: [dynamic][2]i32) {
    // randomly select a waypoint from the list and assign it as target pos for the enemy
    if enemy.has_reached_target{
        target_idx:= rand.uint32_range(0, u32(len(wayPoints))) 
        // fmt.printfln("idx: %v", target_idx)
        enemy.target_idx = i32(target_idx)
        enemy.target_pos = wayPoints[target_idx]
    } else {
        // move enemy to target tile
    }
}

draw_enemy :: proc(enemy: Enemy, game: Game) {
    pos := grid_to_world({enemy.grid_pos[0], enemy.grid_pos[1]}, 0)
    enemy_pos := rl.Vector3{pos.x, TILE_SIZE / 2.0, pos.z}
    rl.DrawModelEx(game.models["enemy"], enemy_pos, rl.Vector3{0, 1, 0}, 0.0, 1.0, rl.RAYWHITE)
}