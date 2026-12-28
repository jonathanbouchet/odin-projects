package main

import rl "vendor:raylib"

Entity :: struct {
    position: rl.Vector2,
    texture: rl.Texture2D,
}

draw_props :: proc(game: Game) {
    for p in game.props {
        rl.DrawTextureEx(p.texture, p.position, 0, 1.5, rl.RAYWHITE)
    }
}