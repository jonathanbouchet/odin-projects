#+feature dynamic-literals
package main3

import "core:mem"
import "core:math"
import "core:fmt"
import "core:strings"
import rl "vendor:raylib"

WIDTH :: 600
HEIGHT :: 600
FPS :: 60
// BACKGROUND :: rl.Color{0, 0, 28, 255}
BACKGROUND :: rl.Color{20, 20, 20, 255}
GREEN :: rl.Color{57, 255, 20, 255}
PLAYER_ROTATION_SPEED :: 180
PLAYER_THRUST :: 100
PLAYER_DRAG :: 2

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

draw_horizontal :: proc(c: Car) {
    rotation_degrees := c.angle * 180.0 / math.PI
    for idx := 0 ;idx <= c.model.num_frames - 1; idx += 1 {
        layer := f32((c.model.num_frames - 1) - idx)

        src_rect := rl.Rectangle{
            f32(idx) * c.model.frame_width,
            0,
            c.model.frame_width,
            c.model.frame_height,
        }
        dest_rect := rl.Rectangle{
            math.round(c.pos.x),
            math.round(c.pos.y + layer * c.model.spread),
            c.model.frame_width * c.model.scale,
            c.model.frame_height * c.model.scale,
        }
        origin := rl.Vector2{dest_rect.width / 2, dest_rect.height / 2}
        rl.DrawTexturePro(c.model.texture, src_rect, dest_rect, origin, rotation_degrees, rl.RAYWHITE)
    }
}

draw_vertical :: proc(c: Car) {
    rotation_degrees := c.angle * 180.0 / math.PI
    // draw from bottom slice up to the roof
    for idx := c.model.num_frames - 1; idx >= 0; idx -= 1 {
        layer := f32((c.model.num_frames - 1) - idx)

        src_rect := rl.Rectangle{
            0,
            f32(idx) * c.model.frame_height,
            c.model.frame_width,
            c.model.frame_height,
        }
        dest_rect := rl.Rectangle{
            math.round(c.pos.x),
            math.round(c.pos.y - layer * c.model.spread),
            c.model.frame_width * c.model.scale,
            c.model.frame_height * c.model.scale,
        }
        origin := rl.Vector2{dest_rect.width / 2, dest_rect.height / 2}
        rl.DrawTexturePro(c.model.texture, src_rect, dest_rect, origin, rotation_degrees, rl.RAYWHITE)
    }
}

update_car :: proc(c: ^Car, dt: f32) {
    throttle: f32 = 0
    if rl.IsKeyDown(.W) || rl.IsKeyDown(.UP)   do throttle += 1
    if rl.IsKeyDown(.S) || rl.IsKeyDown(.DOWN) do throttle -= 1

    steer: f32 = 0
    if rl.IsKeyDown(.A) || rl.IsKeyDown(.LEFT)  do steer -= 1
    if rl.IsKeyDown(.D) || rl.IsKeyDown(.RIGHT) do steer += 1

    forward := rl.Vector2{math.cos(c.angle), math.sin(c.angle)} // if frames are drawn horizontally
    //forward := rl.Vector2Rotate(rl.Vector2{0, 1}, c.angle).   // if frames are drawn vertically
    right   := rl.Vector2{-forward.y, forward.x}

    // apply Acceleration
    if throttle > 0 {
        c.vel += forward * (throttle * c.accel * dt)
    } else if throttle < 0 {
        c.vel += forward * (throttle * c.reverse_accel * dt)
    }

    // decompose Velocity into Forward and Lateral components
    forward_speed := rl.Vector2DotProduct(c.vel, forward)
    lateral_speed := rl.Vector2DotProduct(c.vel, right)

    // steering (scaled by speed so you can't spin in place)
    speed_factor := math.clamp(abs(forward_speed) / 100.0, 0.0, 1.0)
    // Flip steering when reversing
    dir_sign: f32 = forward_speed >= 0 ? 1.0 : -1.0
    c.angle += steer * c.turn_speed * speed_factor * dir_sign * dt

    // apply Tire Grip (kill sideways drift) & Rolling Drag
    // Hold Space to drift (reduces grip)
    current_grip := rl.IsKeyDown(.SPACE) ? c.grip * 0.25 : c.grip
    lateral_speed *= math.pow(1.0 - current_grip, dt * 60.0)
    forward_speed *= math.pow(1.0 - c.drag, dt * 60.0)

    // clamp max speed
    forward_speed = math.clamp(forward_speed, -c.max_speed * 0.5, c.max_speed)

    // reconstruct Velocity and Move
    c.vel = (forward * forward_speed) + (right * lateral_speed)
    c.pos += c.vel * dt
}

draw_car :: proc(c: Car, debug_forward := false) {
    if debug_forward {
        forward := rl.Vector2{math.cos(c.angle), math.sin(c.angle)} // if frames are drawn horizontally
        // forward := rl.Vector2Rotate(rl.Vector2{0, 1}, c.angle) // if frames are drawn vertically
        rl.DrawLineV(c.pos, c.pos + forward * 100.0, rl.PURPLE)
    }

    // rotation_degrees := c.angle * 180.0 / math.PI

    if c.model.orientation == .HORIZONTAL {
        draw_horizontal(c)
    } else {
        draw_vertical(c)
    }

    // Draw from bottom slice up to the roof
    // for idx := c.model.num_frames - 1; idx >= 0; idx -= 1 {
    //     layer := f32((c.model.num_frames - 1) - idx)

    //     src_rect := rl.Rectangle{
    //         0,
    //         f32(idx) * c.model.frame_height,
    //         c.model.frame_width,
    //         c.model.frame_height,
    //     }
    //     dest_rect := rl.Rectangle{
    //         math.round(c.pos.x),
    //         math.round(c.pos.y - layer * c.model.spread),
    //         c.model.frame_width * c.model.scale,
    //         c.model.frame_height * c.model.scale,
    //     }
    //     origin := rl.Vector2{dest_rect.width / 2, dest_rect.height / 2}
    //     rl.DrawTexturePro(c.model.texture, src_rect, dest_rect, origin, rotation_degrees, rl.RAYWHITE)
    // }
}

draw_debug :: proc() {
    /*
    various "debug" utils:
    - draw the FPS number
    - draw lines, h and v, representing the mid-screen
    */
	fps_str := strings.clone_to_cstring(fmt.tprintf("FPS: %v", rl.GetFPS()))
    defer delete(fps_str)
	rl.DrawText(fps_str, 0, 0, 20, GREEN)
    rl.DrawLineV(rl.Vector2{0, HEIGHT/2}, {WIDTH, HEIGHT/2}, GREEN)
    rl.DrawLineV(rl.Vector2{WIDTH/2, 0}, {WIDTH/2, HEIGHT}, GREEN)
}

main :: proc() {
    // entry point
    tracking: mem.Tracking_Allocator
    mem.tracking_allocator_init(&tracking, context.allocator)
    context.allocator = mem.tracking_allocator(&tracking)

    defer {
        fmt.println("Memory statistics:")
        fmt.printfln("  Current:   %d bytes", tracking.current_memory_allocated)
        fmt.printfln("  Peak:      %d bytes", tracking.peak_memory_allocated)
        fmt.printfln("  Allocated: %d bytes total", tracking.total_memory_allocated)
        fmt.printfln("  Freed:     %d bytes total", tracking.total_memory_freed)
        fmt.printfln("  Allocations: %d", tracking.total_allocation_count)
        fmt.printfln("  Frees:       %d", tracking.total_free_count)

        if len(tracking.allocation_map) > 0 {
            fmt.eprintf("\nUnfreed allocations: %d\n", len(tracking.allocation_map))

            for _, entry in tracking.allocation_map {
                fmt.eprintf(
                    "  %d bytes allocated at %v\n",
                    entry.size,
                    entry.location,
                )
            }
        }

        if len(tracking.bad_free_array) > 0 {
            fmt.eprintf(
                "\nIncorrect frees: %d\n",
                len(tracking.bad_free_array),
            )

            for entry in tracking.bad_free_array {
                fmt.eprintf(
                    "  %p freed at %v\n",
                    entry.memory,
                    entry.location,
                )
            }
        }

        mem.tracking_allocator_destroy(&tracking)
    }

    rl.SetConfigFlags({.MSAA_4X_HINT, .VSYNC_HINT, .WINDOW_HIGHDPI})
    rl.InitWindow(WIDTH, HEIGHT, "character animation")
    rl.SetTargetFPS(FPS)    

    // model: Sprite_Model = {
    //     texture = rl.LoadTexture("assets/van.png"),
    //     num_frames = 20,
    //     current_frame = 0,
    //     frame_width = 14,
    //     frame_height = 37,
    //     rotation = 45.0,
    //     rotation_speed = 45,
    //     spread = 1.0,
    //     scale = 1.0,
    //     reversed = false,
    //     orientation = .VERTICAL
    // }

    // model: Sprite_Model = {
    //     texture = rl.LoadTexture("assets/CarSlices.png"),
    //     num_frames = 11,
    //     current_frame = 0,
    //     frame_width = 15,
    //     frame_height = 32,
    //     rotation = 45.0,
    //     rotation_speed = 45,
    //     spread = 1.0,
    //     scale = 1.0,
    //     reversed = true,
    //     orientation = .HORIZONTAL,
    // }

    // model: Sprite_Model = {
    //     texture = rl.LoadTexture("assets/car_test2.png"),
    //     num_frames = 8,
    //     current_frame = 0,
    //     frame_width = 32,
    //     frame_height = 32,
    //     rotation = 45.0,
    //     rotation_speed = 45,
    //     spread = 4.0,
    //     scale = 4.0,
    //     reversed = true,
    //     orientation = .HORIZONTAL,
    // }

    model: Sprite_Model = {
        texture = rl.LoadTexture("assets/SpriteStack_Cars/YellowCar.png"),
        num_frames = 8,
        current_frame = 0,
        frame_width = 16,
        frame_height = 16,
        rotation = 45.0,
        rotation_speed = 45,
        spread = 2.0,
        scale = 2.0,
        reversed = true,
        orientation = .HORIZONTAL,
    }

    car := Car{
        pos           = {160, 90},
        vel           = {0, 0},
        angle         = 0,//math.PI,
        accel         = 350.0, // Reaches max speed in ~0.8 seconds
        reverse_accel = 200.0, // Slower acceleration in reverse
        max_speed     = 280.0, // Fast enough to cross a 320px screen in ~1.1s
        turn_speed    = 2.2,   // Radians/sec (~240 degrees/sec)
        grip          = 0.18,  // Snappy cornering with slight natural slip
        drag          = 0.02,  // Gentle coasting deceleration when off the gas
        model = model,
    }

    for !rl.WindowShouldClose() {
        // update
        dt := rl.GetFrameTime()
        update_car(&car, dt)

        // render
        rl.BeginDrawing()
        rl.ClearBackground(BACKGROUND)
        draw_car(car, true)
        draw_debug()
        rl.EndDrawing()
    }
    rl.CloseWindow()
}