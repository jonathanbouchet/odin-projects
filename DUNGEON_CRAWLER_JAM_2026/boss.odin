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
	has_played: bool = false
	fmt.printfln("boss time: %v", game.boss_duration)
	if !has_played{
		factor_sword: f32 = 1.5 if game.ui.sword.state == .EQUIPPED else 1.0
		for hb, idx in game.boss.hit_boxes{
			if rl.CheckCollisionPointRec(rl.GetMousePosition(), hb) && rl.IsMouseButtonPressed(.LEFT){
				if idx == 0 {
					// head
					game.boss.hp -= (15*factor_sword)
					has_played = true
					game.state = .RUN
					restart(game, enemy)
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
					// enemy_grid_to_world(enemy)
					// enemy.state = .PATROL
					// game.ui.start_button.state = .ACTIVE
					// game.ui.restart_button.state = .ACTIVE
					// game.ui.show_hints.state = .ACTIVE
					// game.ui.restart_from_hint_button.state = .ACTIVE
					// game.ui.restart_button_win.state = .ACTIVE
					if game.boss.hp <= 0 {
						game.state = .WON
					}
					break
				} else if idx == 1 {
					// torse
					game.boss.hp -= (10*factor_sword)
					has_played = true
					game.state = .RUN
					restart(game, enemy)
					// game.ui.mirror.state = .FREE
					// game.ui.sword.state = .FREE
					// {
					// 	if len(game.items) == 0{
					// 		append(&game.items, make_mirror())
					// 		append(&game.items, make_sword())
					// 	} else if len(game.items) == 1 {
					// 		if game.items[0].name =="mirror"{
					// 			append(&game.items, make_sword())
					// 		} else {
					// 			append(&game.items, make_mirror())
					// 		}
					// 	}
					// }
					// enemy.grid_pos = {1, 10} // TO DO: randomize
					// enemy_grid_to_world(enemy)
					// enemy.state = .PATROL
					// game.ui.start_button.state = .ACTIVE
					// game.ui.restart_button.state = .ACTIVE
					// game.ui.show_hints.state = .ACTIVE
					// game.ui.restart_from_hint_button.state = .ACTIVE
					// game.ui.restart_button_win.state = .ACTIVE
					if game.boss.hp <= 0 {
						game.state = .WON
					}
					break
				} else if idx == 2 {
					// leg
					game.boss.hp -= (5*factor_sword)
					has_played = true
					game.state = .RUN
					restart(game, enemy)
					// game.ui.mirror.state = .FREE
					// game.ui.sword.state = .FREE
					// {
					// 	if len(game.items) == 0{
					// 		append(&game.items, make_mirror())
					// 		append(&game.items, make_sword())
					// 	} else if len(game.items) == 1 {
					// 		if game.items[0].name =="mirror"{
					// 			append(&game.items, make_sword())
					// 		} else {
					// 			append(&game.items, make_mirror())
					// 		}
					// 	}
					// }
					// enemy.grid_pos = {1, 10} // TO DO: randomize
					// enemy_grid_to_world(enemy)
					// enemy.state = .PATROL
					// game.ui.start_button.state = .ACTIVE
					// game.ui.restart_button.state = .ACTIVE
					// game.ui.show_hints.state = .ACTIVE
					// game.ui.restart_from_hint_button.state = .ACTIVE
					// game.ui.restart_button_win.state = .ACTIVE
					if game.boss.hp <= 0 {
						game.state = .WON
					}
					break
				}
			}
        }
    }
}