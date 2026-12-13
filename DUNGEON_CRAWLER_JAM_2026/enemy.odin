package main

import "core:fmt"
import "core:math/rand"
import rl "vendor:raylib"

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
        fmt.printfln("waypoint %v pos: %v, enemy_pos:%v, dist: %v", i, waypoint_pos, enemy_grid_pos, dist_sq)
    }
}

update_enemy :: proc(enemy: ^Enemy, wayPoints: [dynamic][2]i32) {
    // randomly select a waypoint from the list and assign it as target pos for the enemy
    idx:= rand.uint32_range(0, u32(len(wayPoints))) 
    fmt.printfln("idx: %v", idx)
    enemy.target_pos = wayPoints[idx] 
}

draw_enemy :: proc(enemy: Enemy, game: Game) {
    pos := grid_to_world({enemy.grid_pos[0], enemy.grid_pos[1]}, 0)
    enemy_pos := rl.Vector3{pos.x, TILE_SIZE / 2.0, pos.z}
    rl.DrawModelEx(game.models["enemy"], enemy_pos, rl.Vector3{0, 1, 0}, 0.0, 1.0, rl.RAYWHITE)
}