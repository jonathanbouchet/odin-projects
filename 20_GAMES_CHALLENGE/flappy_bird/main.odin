package flappy_bird

import "core:mem"
import "core:fmt"
import "core:math/rand"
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

Game_State :: enum {
    TITLE,
    RUN,
    LOST,
    SCORE,
}

Game :: struct {
    player: Player,
    obstacles: Obstacles,
    debug: bool,
    state: Game_State,
    score: i32,
    textures: Obstacles_Set, 
    background_texture: [dynamic]Animated_Texture,
    font: rl.Font,
}

Animated_Texture :: struct {
    texture: rl.Texture,
    position: [2]f32,
    offset: f32,
    speed: i32,
}

make_anim_texture :: proc (texture: rl.Texture, position: [2]f32, offset: f32, speed: i32) -> Animated_Texture {
    return Animated_Texture{
        texture = texture, 
        position = position, 
        offset = offset, 
        speed = speed,
    }
}

update_animated_texture :: proc (anim_texture: ^Animated_Texture) {
    dt := rl.GetFrameTime()
    anim_texture.position.x -= f32(dt) * f32(anim_texture.speed)
    if (anim_texture.position.x + f32(anim_texture.texture.width)) < 0 {
        anim_texture.position.x = f32(anim_texture.offset)*f32(anim_texture.texture.width)
    }
}

draw_animated_texture :: proc (anim_texture: Animated_Texture) {
    rl.DrawTextureV(anim_texture.texture, anim_texture.position, rl.RAYWHITE)
}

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
    textures: [2]rl.Texture,
}

Obstacles :: struct {
    obstacles: [dynamic]Obstacle,
    frame_timer: f32,
    frame_length: f32,
}

Obstacles_Set :: struct {
    pair: [dynamic][2]rl.Texture,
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

spawn_obstacles :: proc(obs: ^Obstacles, obs_set: Obstacles_Set) {
    dt := rl.GetFrameTime()
    obs.frame_timer += dt
    if obs.frame_timer > obs.frame_length {
        obs.frame_timer = 0
        roll := rand.int32_range(0,i32(len(obs_set.pair)))
        textures := obs_set.pair[roll]
        obstacle := Obstacle {
            position = {WIDTH + f32(textures[0].width), HEIGHT/2}, //add a small offset in x for smoother spawning
            speed = 80,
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
        if ob.position.x + f32(ob.textures[0].width) < 0 {
            ordered_remove(&obs.obstacles, i)
        }
    }
}

check_collisions :: proc(p: Player, o: Obstacles) {
    player_bb := player_bb(p)
    for ob in o.obstacles {
        ob_bbs := obstacles_bb(ob)
        if rl.CheckCollisionBoxes(player_bb, ob_bbs[0]){
            // fmt.printfln("collision of player %v with top obstacle: %v", player_bb, ob_bbs[0])
        } 
        if rl.CheckCollisionBoxes(player_bb, ob_bbs[1]) {
            // fmt.printfln("collision of player %v with bottom obstacle: %v", player_bb, ob_bbs[1])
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
        if (ob.position.x + f32(ob.textures[0].width)/2) < (p.position.x - f32(p.textures[p.current_frame].width)){
            s += 1
        }
    }
    return s
}

draw_score :: proc(game: Game) {
    score_str := strings.clone_to_cstring(fmt.tprintf("%v",game.score))
    defer delete(score_str)
    score_str_pos := rl.Vector2{WIDTH/2 - 10, 50}
    font_size: f32 = 30
    spacing: f32 = 1
    rl.DrawTextEx(game.font, score_str, score_str_pos, font_size, spacing, rl.Color{51, 48, 48, 255})
}

draw_debug :: proc(game: Game) {
    /*
    various "debug" utils:
    - draw the FPS number
    - draw lines, h and v, representing the mid-screen
    */
    fps_str := strings.clone_to_cstring(fmt.tprintf("FPS: %v", rl.GetFPS()))
    defer delete(fps_str)
    obstacles_num_str := strings.clone_to_cstring(fmt.tprintf("# obstacles: %v", len(game.obstacles.obstacles)))
    defer delete(obstacles_num_str)
    score_str := strings.clone_to_cstring(fmt.tprintf("SCORE: %v", game.score))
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

    // load assets
    font := rl.LoadFontEx("assets/font/ka1.ttf", 64, nil, 0)

    background_fixed := rl.LoadTexture("assets/textures/background-2.png")
    background_animated_1 := rl.LoadTexture("assets/textures/background-3.png")
    background_animated_2 := rl.LoadTexture("assets/textures/background-4.png")

    background_00 := make_anim_texture(texture = background_animated_1, position = rl.Vector2{}, offset = 1, speed = 5)
    background_01 := make_anim_texture(texture = background_animated_1, position = rl.Vector2{f32(background_animated_1.width), 0}, offset = 1, speed = 5)

    background_10 := make_anim_texture(texture = background_animated_2, position = rl.Vector2{}, offset = 1, speed = 20)
    background_11 := make_anim_texture(texture = background_animated_2, position = rl.Vector2{f32(background_animated_2.width), 0}, offset = 1, speed = 20)
    background_12 := make_anim_texture(texture = background_animated_2, position = rl.Vector2{f32(2*background_animated_2.width), 0}, offset = 1, speed = 20)

    background_textures:= make([dynamic]Animated_Texture, 5, context.allocator)
    append(&background_textures, background_00, background_01, background_10, background_11, background_12)
    defer delete(background_textures)

    defer rl.UnloadTexture(background_fixed)
    defer rl.UnloadTexture(background_animated_1)
    defer rl.UnloadTexture(background_animated_2)

    // player
    player := Player {
        position = {WIDTH/4, HEIGHT/3},
        dimension = {30, 30},
        color = BLUE,
        textures = [3]rl.Texture{
            rl.LoadTexture("assets/textures/boy_42x28-1.png"),
            rl.LoadTexture("assets/textures/boy_42x28-2.png"),
            rl.LoadTexture("assets/textures/boy_42x28-3.png"),
        },
        frame_timer = 0,
        frame_length = 0.2,
        speed_factor = 1,
        current_frame = 0,
    }

    // container for spawn of pair obstacles
    obs := Obstacles{
        frame_length = 3,
    }
    defer delete(obs.obstacles)

    // obstacles textures
    obs_set := Obstacles_Set{}
    defer delete(obs_set.pair)
    append(&obs_set.pair, [2]rl.Texture{
        rl.LoadTexture("assets/textures/tube_top_45x300.png"),
        rl.LoadTexture("assets/textures/tube_bottom_45x45.png"),
    })
    append(&obs_set.pair, [2]rl.Texture{
        rl.LoadTexture("assets/textures/tube_top_45x45.png"),
        rl.LoadTexture("assets/textures/tube_bottom_45x300.png"),
    })
    append(&obs_set.pair, [2]rl.Texture{
        rl.LoadTexture("assets/textures/tube_top_45x200.png"),
        rl.LoadTexture("assets/textures/tube_bottom_45x200.png"),
    })

    game:= Game {
        player = player,
        obstacles = obs,
        debug = true,
        state = .TITLE,
        score = 0,
        textures = obs_set, // textures for obstacles
        font = font,
        background_texture = background_textures,
    }

    score: i32 = 0

    for !rl.WindowShouldClose() {
        // update
        dt := rl.GetFrameTime()
        for anim_texture in 0..<len(background_textures) {
            update_animated_texture(&background_textures[anim_texture])
        }
        spawn_obstacles(&obs, obs_set)
        update_player(&player)
        update_player_animation(&player, dt)
        update_obstacles(&obs)
        check_collisions(player, obs)
        // clean_obstacles(&obs)
        game.score = calculate_score(player, obs)

        rl.BeginDrawing()
        rl.ClearBackground(BACKGROUND)
        rl.DrawTextureV(background_fixed, rl.Vector2{}, rl.RAYWHITE)
        for anim_texture in 0..<len(background_textures) {
            draw_animated_texture(background_textures[anim_texture])
        }
        draw_obstacles(obs)
        draw_player(player)
        // draw_bbs(player, obs)
        draw_score(game)
        draw_debug(game)
        rl.EndDrawing()
    }
    rl.CloseWindow()
}