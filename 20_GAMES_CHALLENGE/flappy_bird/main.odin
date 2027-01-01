package flappy_bird

import "core:mem"
import "core:fmt"
import "core:strings"
import rl "vendor:raylib"

WIDTH :: 288
HEIGHT :: 512
FPS :: 60
BLACK :: rl.Color{20, 20, 20, 255}
BACKGROUND :: rl.Color{66, 61, 77, 255}
GREEN :: rl.Color{57, 255, 20, 255}
BLUE :: rl.Color{0, 0, 28, 255}
GRAVITY :: 0
SPAWNTIME :: 1 // 1 second

Player :: struct {
    position: rl.Vector2,
    velocity: rl.Vector2,
    dimension: rl.Vector2,
    color: rl.Color,
    textures: [3]rl.Texture,
    frame_timer: f32,
    frame_length: f32,
    speed_factor: f32,
    current_frame: i32,
}

player_bb :: proc(p: Player) -> rl.BoundingBox {
    return rl.BoundingBox{
        rl.Vector3{
            p.position.x - f32(p.textures[0].width)/2, 
            p.position.y - f32(p.textures[0].height)/2, 0
        },
        rl.Vector3{
            p.position.x + f32(p.textures[0].width)/2, 
            p.position.y + f32(p.textures[0].height)/2, 0
        }
    }
}

update_player_animation :: proc(p: ^Player, dt: f32){
    p.frame_timer += dt * p.speed_factor
        if p.frame_timer > p.frame_length {
            p.current_frame += 1
            p.frame_timer = 0
            if p.current_frame >= len(p.textures) {
                p.current_frame = 0
            }
        }
}

Obstacle :: struct {
    position: rl.Vector2,
    velocity: rl.Vector2,
    speed: f32,
    top_length: f32,
    bottom_length: f32,
    width: f32,
    top_color: rl.Color,
    bottom_color: rl.Color,
    textures: [2]rl.Texture,
}

Obstacles :: struct {
    obstacles: [dynamic]Obstacle,
    frame_timer: f32,
    frame_length: f32,
}

obstacles_bb :: proc(o: Obstacle) -> [2]rl.BoundingBox {
    // fmt.printfln("position: %v", o.position)
    top_bb := rl.BoundingBox {
        rl.Vector3{o.position.x - f32(o.textures[0].width)/2, 0, 0},
        rl.Vector3{o.position.x + f32(o.textures[0].width)/2, f32(o.textures[0].height), 0},
    }
    bottom_bb := rl.BoundingBox {
        rl.Vector3{o.position.x - f32(o.textures[0].width)/2, f32(HEIGHT - o.textures[1].height), 0},
        rl.Vector3{o.position.x + f32(o.textures[0].width)/2, HEIGHT, 0},
    }

    return [2]rl.BoundingBox{top_bb, bottom_bb}
}

spawn_obstacles :: proc(obs: ^Obstacles, textures: [2]rl.Texture) {
    dt := rl.GetFrameTime()
    obs.frame_timer += dt
    if obs.frame_timer > obs.frame_length {
        obs.frame_timer = 0
        obstacle := Obstacle {
            position = {WIDTH + f32(textures[0].width), HEIGHT/2}, //add a small offset in x for smoother spawning
            speed = 80,
            top_length = 200,
            bottom_length = 100,
            width = 50,
            top_color = rl.RED,
            bottom_color = rl.YELLOW,
            textures = textures,
        }
        append(&obs.obstacles, obstacle)
    }
}

update_player :: proc(player: ^Player) {
    dt := rl.GetFrameTime()

    // Euler integration
    player.velocity.x = 0

    if rl.IsKeyPressed(.SPACE) {
        player.velocity.y = -300
    }

    player.velocity.y += GRAVITY * dt

    player.position.x += player.velocity.x * dt
    player.position.y += player.velocity.y * dt
}

update_obstacles :: proc(obs: ^Obstacles) {
    dt := rl.GetFrameTime()

    for &ob in obs.obstacles {
        // Euler integration
        ob.velocity.y = 0
        ob.velocity.x = -1 * ob.speed

        ob.position.x += ob.velocity.x * dt
        ob.position.y += ob.velocity.y * dt
    }
}

clean_obstacles :: proc(obs: ^Obstacles) {
    for i in 0..<len(obs.obstacles){
        ob := obs.obstacles[i]
        if ob.position.x + ob.width < 0 {
            ordered_remove(&obs.obstacles, i)
        }
    }
}

check_collisions :: proc(p: Player, o: Obstacles) {
    player_bb := player_bb(p)
    for ob in o.obstacles {
        ob_bbs := obstacles_bb(ob)
        if rl.CheckCollisionBoxes(player_bb, ob_bbs[0]){
            fmt.printfln("collision of player %v with top obstacle: %v", player_bb, ob_bbs[0])
        } 
        if rl.CheckCollisionBoxes(player_bb, ob_bbs[1]) {
            fmt.printfln("collision of player %v with bottom obstacle: %v", player_bb, ob_bbs[1])
        }
    }
}

draw_player :: proc(p: Player) {
    rl.DrawTextureV(
        p.textures[p.current_frame], 
        {
            p.position.x - f32(p.textures[0].width)/2, 
            p.position.y - f32(p.textures[0].height)/2,},
        rl.RAYWHITE
    )
}

draw_obstacles :: proc(obs: Obstacles) {
    for ob in obs.obstacles {
        rl.DrawRectangleV(
            rl.Vector2{ob.position.x, 0}, 
            rl.Vector2{ob.width, ob.top_length}, 
            ob.top_color
        )
        rl.DrawRectangleV(
            rl.Vector2{ob.position.x, HEIGHT - ob.bottom_length}, 
            rl.Vector2{ob.width, ob.top_length}, 
            ob.bottom_color
        )
    }
}

draw_obstacles_with_textures :: proc(obs: Obstacles) {
    for ob in obs.obstacles {
        rl.DrawTextureV(
            ob.textures[0],
            rl.Vector2{ob.position.x - f32(ob.textures[0].width)/2, 0}, 
            rl.RAYWHITE,
        )
        rl.DrawTextureV(
            ob.textures[1],
            rl.Vector2{ob.position.x - f32(ob.textures[1].width)/2, HEIGHT - f32(ob.textures[1].height)}, 
            rl.RAYWHITE,
        )
    }
}

draw_bbs :: proc(p: Player, o: Obstacles) {
    player_bb := player_bb(p)
    rl.DrawRectangleLinesEx(
        rl.Rectangle{
            p.position.x - f32(p.textures[0].width)/2, 
            p.position.y - f32(p.textures[0].height)/2, 
            f32(p.textures[0].width),
            f32(p.textures[0].height)
        },
        1,
        rl.RAYWHITE,
    )
    for ob in o.obstacles {
        ob_bbs := obstacles_bb(ob)
        // fmt.printfln("ob_bbs: %v", ob_bbs)
        rl.DrawRectangleLinesEx(
            rl.Rectangle{
                ob.position.x - f32(ob.textures[0].width)/2, 
                0, 
                f32(ob.textures[0].width),
                f32(ob.textures[0].height)
            },
            1,
            rl.RAYWHITE,
        )
        rl.DrawRectangleLinesEx(
            rl.Rectangle{
                ob.position.x - f32(ob.textures[1].width)/2, 
                HEIGHT - f32(ob.textures[1].height), 
                f32(ob.textures[1].width),
                f32(ob.textures[1].height),
            },
            1,
            rl.RAYWHITE,
        )
    }
    
    // using BB's
    // for ob in o.obstacles {
    //     ob_bbs := obstacles_bb(ob)
    //     // fmt.printfln("ob_bbs: %v", ob_bbs)
    //     rl.DrawRectangleLinesEx(
    //         rl.Rectangle{
    //             ob_bbs[0].min.x, 
    //             ob_bbs[0].min.y, 
    //             ob_bbs[0].max.x- ob_bbs[0].min.x, 
    //             ob_bbs[0].max.y,// - ob_bbs[0].min.y, 
    //         },
    //         2,
    //         rl.PINK,
    //     )
    //     rl.DrawRectangleLinesEx(
    //         rl.Rectangle{
    //             ob_bbs[1].min.x, 
    //             ob_bbs[1].min.y, 
    //             ob_bbs[1].max.x - ob_bbs[0].min.x, 
    //             ob_bbs[1].max.y - ob_bbs[0].min.y, 
    //         },
    //         2,
    //         rl.PINK,
    //     )
}

calculate_score :: proc(p: Player, obs: Obstacles) -> i32{
    s:i32 = 0
    for i in 0..<len(obs.obstacles){
        ob := obs.obstacles[i]
        if (ob.position.x + ob.width/2) < (p.position.x - f32(p.textures[p.current_frame].width)){
            s += 1
        }
    }
    return s
}

draw_debug :: proc(obstacles: Obstacles, score: i32) {
    /*
    various "debug" utils:
    - draw the FPS number
    - draw lines, h and v, representing the mid-screen
    */
    fps_str := strings.clone_to_cstring(fmt.tprintf("FPS: %v", rl.GetFPS()))
    defer delete(fps_str)
    obstacles_num_str := strings.clone_to_cstring(fmt.tprintf("# obstacles: %v", len(obstacles.obstacles)))
    defer delete(obstacles_num_str)
    score_str := strings.clone_to_cstring(fmt.tprintf("SCORE: %v", score))
    defer delete(score_str)
	rl.DrawText(fps_str, 0, 0, 10, GREEN)
    rl.DrawText(obstacles_num_str, 0, 10, 10, GREEN)
    rl.DrawText(score_str, 0, 20, 10, GREEN)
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
    rl.InitWindow(WIDTH, HEIGHT, "flappy bird")
    rl.SetTargetFPS(FPS)

    player := Player {
        position = {WIDTH/4, HEIGHT/3},
        dimension = {30, 30},
        color = BLUE,
        textures = [3]rl.Texture{
            rl.LoadTexture("boy_42x28-1.png"),
            rl.LoadTexture("boy_42x28-2.png"),
            rl.LoadTexture("boy_42x28-3.png"),
        },
        frame_timer = 0,
        frame_length = 0.2,
        speed_factor = 1,
        current_frame = 0,
    }

    obs := Obstacles{
        frame_length = 2,
    }
    defer delete(obs.obstacles)
    textures: [2]rl.Texture = {
        // rl.LoadTexture("tube_top_45x200.png"),
        // rl.LoadTexture("tube_bottom_45x200.png")
        rl.LoadTexture("tube_top_45x45.png"),
        rl.LoadTexture("tube_bottom_45x200.png")
    }

    score: i32 = 0

    for !rl.WindowShouldClose() {
        // update
        dt := rl.GetFrameTime()
        spawn_obstacles(&obs, textures)
        update_player(&player)
        update_player_animation(&player, dt)
        update_obstacles(&obs)
        check_collisions(player, obs)
        // clean_obstacles(&obs)
        score = calculate_score(player, obs)

        rl.BeginDrawing()
        rl.ClearBackground(BACKGROUND)
        // draw_obstacles(obs)
        draw_obstacles_with_textures(obs)
        draw_player(player)
        // draw_bbs(player, obs)
        draw_debug(obs, score)
        rl.EndDrawing()
    }
    rl.CloseWindow()
}