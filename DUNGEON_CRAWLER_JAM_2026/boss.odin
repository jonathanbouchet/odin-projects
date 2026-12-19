package main

import "core:fmt"
import rl "vendor:raylib"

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

update_fight :: proc(game: ^Game, enemy: ^Enemy) {
    factor_sword: f32 = 2.0 if game.ui.sword.state == .EQUIPPED else 1.0
    for hb, idx in game.boss.hit_boxes{
        if rl.CheckCollisionPointRec(rl.GetMousePosition(), hb) && rl.IsMouseButtonPressed(.LEFT){
            if idx == 0 {
                // head
                game.boss.hp -= (20*factor_sword)
                game.state = .RUN
                game.ui.mirror.state = .FREE
                // game.player.grid_pos = {1, 1}
				// game.player.facing = 0
				game.ui.mirror.state = .FREE
				game.ui.sword.state = .FREE
				enemy.grid_pos = {1, 10} // TO DO: randomize
				enemy_grid_to_world(enemy)
				enemy.state = .PATROL
				game.ui.start_button.state = .ACTIVE
				game.ui.restart_button.state = .ACTIVE
                if game.boss.hp <= 0 {
                    game.state = .WON
                }
                break
            } else if idx == 1 {
                // torse
                game.boss.hp -= (10*factor_sword)
                game.state = .RUN
                game.ui.mirror.state = .FREE
                // game.player.grid_pos = {1, 1}
				// game.player.facing = 0
				game.ui.mirror.state = .FREE
				game.ui.sword.state = .FREE
				enemy.grid_pos = {1, 10} // TO DO: randomize
				enemy_grid_to_world(enemy)
				enemy.state = .PATROL
				game.ui.start_button.state = .ACTIVE
				game.ui.restart_button.state = .ACTIVE
                if game.boss.hp <= 0 {
                    game.state = .WON
                }
                break
            }
            else if idx == 2 {
                // leg
                game.boss.hp -= (5*factor_sword)
                game.state = .RUN
                game.ui.mirror.state = .FREE
                // game.player.grid_pos = {1, 1}
				// game.player.facing = 0
				game.ui.mirror.state = .FREE
				game.ui.sword.state = .FREE
				enemy.grid_pos = {1, 10} // TO DO: randomize
				enemy_grid_to_world(enemy)
				enemy.state = .PATROL
				game.ui.start_button.state = .ACTIVE
				game.ui.restart_button.state = .ACTIVE
                if game.boss.hp <= 0 {
                    game.state = .WON
                }
                break
            }
        }
    }
}