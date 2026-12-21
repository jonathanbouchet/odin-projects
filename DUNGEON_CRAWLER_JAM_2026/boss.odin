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

update_fight :: proc(game: ^Game, enemy: ^Enemy) -> bool {
	has_played: bool = false
	if !has_played{
		factor_sword: f32 = 1.5 if game.ui.sword.state == .EQUIPPED else 1.0
		for hb, idx in game.boss.hit_boxes{
			if rl.CheckCollisionPointRec(rl.GetMousePosition(), hb) && rl.IsMouseButtonPressed(.LEFT){
				if idx == 0 {
					// head
					game.boss.hp -= (15*factor_sword)
					has_played = true
					// game.state = .RUN
					// restart(game, enemy)
					if game.boss.hp <= 0 {
						game.state = .WON
						fmt.printfln("WON here")
						break
					}
				} else if idx == 1 {
					// torse
					game.boss.hp -= (10*factor_sword)
					has_played = true
					// game.state = .RUN
					// restart(game, enemy)
					if game.boss.hp <= 0 {
						game.state = .WON
						fmt.printfln("WON here")
						break
					}
				} else if idx == 2 {
					// leg
					game.boss.hp -= (5*factor_sword)
					has_played = true
					// game.state = .RUN
					// restart(game, enemy)
					if game.boss.hp <= 0 {
						game.state = .WON
						fmt.printfln("WON here")
						break
					}
				}
			}
        }
    }
	return has_played
}