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

update_fight :: proc(game: ^Game) {
    for hb, idx in game.boss.hit_boxes{
        if rl.CheckCollisionPointRec(rl.GetMousePosition(), hb) && rl.IsMouseButtonPressed(.LEFT){
            if idx == 0{
                // head
                game.boss.hp -= 20
            } else if idx == 1{
                // torse
                game.boss.hp -= 10
            }
            else if idx == 2{
                // leg
                game.boss.hp -= 5
            }
        }
    }
    if game.boss.hp <= 0 {
        // game.boss.hp = 0
        game.state = .WON
    }
}