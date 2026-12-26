package main

import "core:math"
// import "core:fmt"
import rl "vendor:raylib"

Orientation :: enum {
    HORIZONTAL,
    VERTICAL,
}

Sprite_Model :: struct {
    texture: rl.Texture2D,
    num_frames: int,
    current_frame: int,
    frame_width: f32,
    frame_height: f32,
    rotation: f32,
    rotation_speed: f32,
    position: rl.Vector2,
    spread: f32,
    scale: f32,
    reversed: bool,   
    orientation: Orientation,
}

Car :: struct {
    pos: rl.Vector2,
    vel: rl.Vector2,
    angle: f32,
    // Tuning parameters
    accel:         f32,
    reverse_accel: f32,
    max_speed:     f32,
    turn_speed:    f32,
    grip:          f32, // 0.0 (ice) to 1.0 (rails)
    drag:          f32, // Rolling resistance    
    model: Sprite_Model,  
}

draw_horizontal :: proc(game: ^Game) {
    // fmt.printfln("Game: %v", game.car)
    rotation_degrees := game.car.angle * 180.0 / math.PI
    for idx := 0 ;idx <= game.car.model.num_frames - 1; idx += 1 {
        layer := f32((game.car.model.num_frames - 1) - idx)

        src_rect := rl.Rectangle{
            f32(idx) * game.car.model.frame_width,
            0,
            game.car.model.frame_width,
            game.car.model.frame_height,
        }
        dest_rect := rl.Rectangle{
            math.round(game.car.pos.x),
            math.round(game.car.pos.y + layer * game.car.model.spread),
            game.car.model.frame_width * game.car.model.scale,
            game.car.model.frame_height * game.car.model.scale,
        }
        origin := rl.Vector2{dest_rect.width / 2, dest_rect.height / 2}
        rl.DrawTexturePro(game.car.model.texture, src_rect, dest_rect, origin, rotation_degrees, rl.RAYWHITE)
    }
}

draw_vertical :: proc(game: ^Game) {
    rotation_degrees := game.car.angle * 180.0 / math.PI
    // draw from bottom slice up to the roof
    for idx := game.car.model.num_frames - 1; idx >= 0; idx -= 1 {
        layer := f32((game.car.model.num_frames - 1) - idx)

        src_rect := rl.Rectangle{
            0,
            f32(idx) * game.car.model.frame_height,
            game.car.model.frame_width,
            game.car.model.frame_height,
        }
        dest_rect := rl.Rectangle{
            math.round(game.car.pos.x),
            math.round(game.car.pos.y - layer * game.car.model.spread),
            game.car.model.frame_width * game.car.model.scale,
            game.car.model.frame_height * game.car.model.scale,
        }
        origin := rl.Vector2{dest_rect.width / 2, dest_rect.height / 2}
        rl.DrawTexturePro(game.car.model.texture, src_rect, dest_rect, origin, rotation_degrees, rl.RAYWHITE)
    }
}

update_car :: proc(game: ^Game, dt: f32) {
    // c := game.car
    throttle: f32 = 0
    if rl.IsKeyDown(.W) || rl.IsKeyDown(.UP)   do throttle += 1
    if rl.IsKeyDown(.S) || rl.IsKeyDown(.DOWN) do throttle -= 1

    steer: f32 = 0
    if rl.IsKeyDown(.A) || rl.IsKeyDown(.LEFT)  do steer -= 1
    if rl.IsKeyDown(.D) || rl.IsKeyDown(.RIGHT) do steer += 1

    forward := rl.Vector2{math.cos(game.car.angle), math.sin(game.car.angle)} // if frames are drawn horizontally
    // forward := rl.Vector2Rotate(rl.Vector2{0, 1}, c.angle)   // if frames are drawn vertically
    right   := rl.Vector2{-forward.y, forward.x}

    // apply Acceleration
    if throttle > 0 {
        game.car.vel += forward * (throttle * game.car.accel * dt)
    } else if throttle < 0 {
        game.car.vel += forward * (throttle * game.car.reverse_accel * dt)
    }

    // decompose Velocity into Forward and Lateral components
    forward_speed := rl.Vector2DotProduct(game.car.vel, forward)
    lateral_speed := rl.Vector2DotProduct(game.car.vel, right)

    // steering (scaled by speed so you can't spin in place)
    speed_factor := math.clamp(abs(forward_speed) / 100.0, 0.0, 1.0)
    // Flip steering when reversing
    dir_sign: f32 = forward_speed >= 0 ? 1.0 : -1.0
    game.car.angle += steer * game.car.turn_speed * speed_factor * dir_sign * dt

    // apply Tire Grip (kill sideways drift) & Rolling Drag
    // Hold Space to drift (reduces grip)
    current_grip := rl.IsKeyDown(.SPACE) ? game.car.grip * 0.25 : game.car.grip
    lateral_speed *= math.pow(1.0 - current_grip, dt * 60.0)
    forward_speed *= math.pow(1.0 - game.car.drag, dt * 60.0)

    // clamp max speed
    forward_speed = math.clamp(forward_speed, -game.car.max_speed * 0.5, game.car.max_speed)

    // reconstruct Velocity and Move
    game.car.vel = (forward * forward_speed) + (right * lateral_speed)
    game.car.pos += game.car.vel * dt
}

draw_car :: proc(game: ^Game, debug_forward := false) {
    if debug_forward {
        forward := rl.Vector2{math.cos(game.car.angle), math.sin(game.car.angle)} // if frames are drawn horizontally
        // forward := rl.Vector2Rotate(rl.Vector2{0, 1}, c.angle) // if frames are drawn vertically
        rl.DrawLineV(game.car.pos, game.car.pos + forward * 100.0, rl.PURPLE)
    }

    // rotation_degrees := c.angle * 180.0 / math.PI

    if game.car.model.orientation == .HORIZONTAL {
        draw_horizontal(game)
    } else {
        draw_vertical(game)
    }
}