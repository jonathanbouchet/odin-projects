package main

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
	grid_pos:    [2]int,
    state: PatrolState,
    patrol_speed: i32,
    search_speed: i32,
}

draw_enemy :: proc(enemy: Enemy, game: Game) {
    pos := grid_to_world({enemy.grid_pos[0], enemy.grid_pos[1]}, 0)
    enemy_pos := rl.Vector3{pos.x, TILE_SIZE / 2.0, pos.z}
    rl.DrawModelEx(game.models["enemy"], enemy_pos, rl.Vector3{0, 1, 0}, 0.0, 1.0, rl.RAYWHITE)
}