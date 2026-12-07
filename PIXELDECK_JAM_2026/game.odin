package main

import "core:fmt"
import "core:strings"
import "core:math/rand"
import rl "vendor:raylib"
import "core:slice"

Shape :: struct {
    id: i32,
    position: rl.Vector2,
    side: i32,
    color: rl.Color,
    radius: f32,
    rotation: f32,
    rotation_speed: f32,
    is_selected: bool,
}

Score :: struct {
    score: i32,
    count_current_pairs: i32,
    count_errors: i32,
}

GAME_STATE :: enum {
    INIT,
    RUN,
    WIN,
    END,
}

Game :: struct {
    state: GAME_STATE,
    score: Score, 
    ui: UI,
    shader: rl.Shader,
    max_shapes: i32, 
    polys: [dynamic]Shape,
    cols_selected: [dynamic]rl.Color,
    gap: f32,
    max_attempts: i32,
    font: rl.Font,
    pair_clicked: [2]Shape,
    num_clicked: i32,
    selected_color: rl.Color,
    render_texture: rl.RenderTexture2D,
    res: bool,
    wave: i32,
    wave_start_time: f32,
    max_time_per_wave: f32, //seconds
    pairs_to_find: i32,
    background_music: rl.Music,
    win_music: rl.Music,
    lost_music: rl.Music,
    just_won: bool,
    just_lost: bool,
}

check_pairs :: proc(clicked_colors: [2]Shape) -> bool {
    if clicked_colors[0].color == clicked_colors[1].color {
        return true
    }
    return false
}

find_index_by_id :: proc(polys: []Shape, id: i32) -> (int, bool) {
    for i in 0..<len(polys) {
        if polys[i].id == id {
            return i, true
        }
    }
    return 0, false
}

generate_polygons :: proc(g: ^Game) {
    for i in 0..<g.max_shapes {
        col: rl.Color
        for {
            col = rl.Color{u8(rand.uint32_max(255)),u8(rand.uint32_max(255)),u8(rand.uint32_max(255)), 255}
            if col != BACKGROUND_GAME {
                break
            }
        }

        for shape_index in 0..<2 {
            side := i32(4)//rand.int32_range(3, 7)
            if shape_index == 1 {
                side = i32(4)//rand.int32_range(3, 8)
            }
            radius := rand.float32_range(MIN_SIZE, MAX_SIZE)

            placed := false
            position: rl.Vector2

            for attempt in 0..<g.max_attempts {
                // Keep the whole bounding circle on screen.
                position = rl.Vector2{
                    rand.float32_range(radius, f32(SCREEN_WIDTH) - radius),
                    rand.float32_range(radius, f32(SCREEN_HEIGHT) - radius),
                }

                overlaps := false
                for existing in g.polys {
                    dx := position.x - existing.position.x
                    dy := position.y - existing.position.y
                    min_distance := radius + existing.radius + g.gap

                    if dx*dx + dy*dy < min_distance*min_distance {
                        overlaps = true
                        break
                    }
                }

                if !overlaps {
                    placed = true
                    break
                }
            }

            if !placed {
                // The screen may be too crowded to fit another shape.
                // Skip it, reduce the radius, or retry with a smaller gap.
                continue
            }

            append(&g.polys, Shape{
                id = i*2 + i32(shape_index),
                position = position,
                side = side,
                color = col,
                radius = radius,
                rotation_speed = rand.float32_range(-180.0, 180.0),
            })
        }

        append(&g.cols_selected, col)
    }

    // add the single shape/color
    // make sure if does not use an existing color
    for {
        g.selected_color = rl.Color{u8(rand.uint32_max(255)),u8(rand.uint32_max(255)),u8(rand.uint32_max(255)), 255}
        if !slice.contains(g.cols_selected[:], g.selected_color) {
            break
        }
    }
    append(&g.polys, Shape{
        id = g.max_shapes*2,
        position=rl.Vector2{rand.float32_range(f32(10), f32(SCREEN_WIDTH-10)), rand.float32_range(f32(10), f32(SCREEN_HEIGHT-10))},
        side=i32(4),
        color = g.selected_color,
        radius = rand.float32_range(MIN_SIZE, MAX_SIZE),
        rotation_speed = rand.float32_range(-10.0, 10.0),
    })
    g.pairs_to_find = i32(len(g.polys)/2)
}

init_game :: proc () -> Game {
    g: Game
    g.state = .INIT
    g.render_texture =  rl.LoadRenderTexture(SCREEN_WIDTH, SCREEN_HEIGHT)
    g.shader = rl.LoadShader("", "assets/bloom.fs")
    g.max_shapes = 2
    g.gap = 2.0
    g.max_attempts = 500
    g.font = rl.LoadFontEx("assets/ARCADECLASSIC.TTF", 64, nil, 0)
    g.score = Score{count_current_pairs = 0}
    g.wave = 1
    g.max_time_per_wave = INITIAL_TIME
    g.wave_start_time = INITIAL_TIME
    g.background_music = rl.LoadMusicStream("assets/loopThree.wav")
    g.win_music = rl.LoadMusicStream("assets/win.wav")
    g.lost_music = rl.LoadMusicStream("assets/loose.wav")

    for i in 0..<g.max_shapes {
        col: rl.Color
        for {
            col = rl.Color{u8(rand.uint32_max(255)),u8(rand.uint32_max(255)),u8(rand.uint32_max(255)), 255}
            if col != BACKGROUND_GAME {
                break
            }
        }

        for shape_index in 0..<2 {
            side := i32(4)//rand.int32_range(3, 7)
            if shape_index == 1 {
                side = i32(4)//rand.int32_range(3, 8)
            }
            radius := rand.float32_range(MIN_SIZE, MAX_SIZE)

            placed := false
            position: rl.Vector2

            for attempt in 0..<g.max_attempts {
                // Keep the whole bounding circle on screen.
                position = rl.Vector2{
                    rand.float32_range(radius, f32(SCREEN_WIDTH) - radius),
                    rand.float32_range(radius, f32(SCREEN_HEIGHT) - radius),
                }

                overlaps := false
                for existing in g.polys {
                    dx := position.x - existing.position.x
                    dy := position.y - existing.position.y
                    min_distance := radius + existing.radius + g.gap

                    if dx*dx + dy*dy < min_distance*min_distance {
                        overlaps = true
                        break
                    }
                }

                if !overlaps {
                    placed = true
                    break
                }
            }

            if !placed {
                // The screen may be too crowded to fit another shape.
                // Skip it, reduce the radius, or retry with a smaller gap.
                continue
            }

            append(&g.polys, Shape{
                id = i*2 + i32(shape_index),
                position = position,
                side = side,
                color = col,
                radius = radius,
                rotation_speed = rand.float32_range(-180.0, 180.0),
            })
        }

        append(&g.cols_selected, col)
    }

    // add the single shape/color
    // make sure if does not use an existing color
    for {
        g.selected_color = rl.Color{u8(rand.uint32_max(255)),u8(rand.uint32_max(255)),u8(rand.uint32_max(255)), 255}
        if !slice.contains(g.cols_selected[:], g.selected_color) {
            break
        }
    }
    append(&g.polys, Shape{
        id = g.max_shapes*2,
        position=rl.Vector2{rand.float32_range(f32(10), f32(SCREEN_WIDTH-10)), rand.float32_range(f32(10), f32(SCREEN_HEIGHT-10))},
        side=i32(4),
        color = g.selected_color,
        radius = rand.float32_range(MIN_SIZE, MAX_SIZE),
        rotation_speed = rand.float32_range(-10.0, 10.0),
    })
    g.pairs_to_find = i32(len(g.polys)/2)
    return g
}

update_game :: proc(game: ^Game) {
    // evaluate gameplay while the round is active.
    if game.state != .RUN {
        return
    }
    // Give completion priority if the final pair and timer expire together.
    if game.score.count_current_pairs == game.pairs_to_find {
        game.pair_clicked = {}
        game.num_clicked = 0
        game.just_won = true
        return
    }

    if game.wave_start_time <= 0 {
        game.pair_clicked = {}
        game.num_clicked = 0
        game.just_lost = true
        return
    }
    
    for &sh in game.polys {
        if rl.CheckCollisionPointCircle(rl.GetMousePosition(), sh.position, sh.radius) && rl.IsMouseButtonPressed(.LEFT) {
            if game.num_clicked == 1{
                fmt.printfln("second pair collision with %v", sh)
                sh.is_selected = true
                game.pair_clicked[1] = sh
                game.num_clicked += 1
                break
            } else {
                fmt.printfln("first pair: collision with %v", sh)
                sh.is_selected = true
                game.pair_clicked[0] = sh
                game.num_clicked += 1
                break
            }
        
        }
    }

    if game.num_clicked == 2 {
        game.res = check_pairs(game.pair_clicked)
        fmt.printfln("start eval")
        if game.res {
            // found a pair
            fmt.printfln("found")
            // Look up both before removing either.
            i, found_i := find_index_by_id(game.polys[:], game.pair_clicked[0].id)
            j, found_j := find_index_by_id(game.polys[:], game.pair_clicked[1].id)

            if found_i && found_j && i != j {
                if i < j {
                    i, j = j, i
                }
                ordered_remove(&game.polys, i)
                ordered_remove(&game.polys, j)
            }
        } else {
            game.score.count_errors += 1
        }
        game.num_clicked = 0
        game.res = false
        game.pair_clicked = {}
        game.score.count_current_pairs = game.max_shapes - i32(len(game.polys)/2)
    }
}

draw_init :: proc(game: Game) {
    rl.BeginDrawing()
    rl.ClearBackground(rl.BLACK)
    game_title_str := strings.clone_to_cstring(fmt.tprint("THE LAST PIXEL"))
    game_title_pos := rl.Vector2{200, 300}
    font_size: f32 = 60
    spacing: f32 = 2
    defer delete(game_title_str)
    rl.DrawTextEx(game.font, game_title_str, game_title_pos, font_size, spacing, rl.RAYWHITE)
    rl.EndDrawing()
}

draw_game :: proc(game: Game) {
    // render
    dt := rl.GetFrameTime()

    rl.BeginTextureMode(game.render_texture)
    rl.ClearBackground(BACKGROUND_GAME)

    for &sh in game.polys {
        sh.rotation += dt * sh.rotation_speed
        rl.DrawPoly(sh.position, sh.side, sh.radius, sh.rotation, sh.color)
    }
    rl.EndTextureMode()

    // Draw the window: clear it, then draw the game through the shader.
    rl.BeginDrawing()
    rl.ClearBackground(BACKGROUND_UI)

    rl.BeginShaderMode(game.shader)
    rl.DrawTextureRec(
        game.render_texture.texture,
        rl.Rectangle{0, 0, f32(SCREEN_WIDTH), -f32(SCREEN_HEIGHT)},
        rl.Vector2{0, 0},
        rl.WHITE,
    )
    rl.EndShaderMode()
}

draw_ui :: proc(game: Game) {
    rl.DrawFPS(0,0)
    {
        num_shapes_str := strings.clone_to_cstring(fmt.tprintf("PAIRS %v", game.score.count_current_pairs))
        defer delete(num_shapes_str)

        num_errors_str := strings.clone_to_cstring(fmt.tprintf("ERRORS %v", game.score.count_errors))
        defer delete(num_errors_str)
        rl.DrawText(num_shapes_str, 0, 20, 20, GREEN)

        pair_str := strings.clone_to_cstring(fmt.tprintf("found pair: %v", game.res))
        defer delete(pair_str)
        rl.DrawText(pair_str, 0, 40, 20, GREEN)

        wave_str := strings.clone_to_cstring(fmt.tprintf("WAVE %v", game.wave))
        defer delete(wave_str)
        rl.DrawText(wave_str, 0, 60, 20, GREEN)

        num_clicked_str := strings.clone_to_cstring(fmt.tprintf("NUM CLICKED: %v", game.num_clicked))
        defer delete(num_clicked_str)
        rl.DrawText(num_clicked_str, 0, 80, 20, GREEN)

        wave_time_str := strings.clone_to_cstring(fmt.tprintf("TIME: %v", i32(game.wave_start_time)))
        defer delete(wave_time_str)
        rl.DrawText(wave_time_str, 0, 100, 20, GREEN)

        game_state_str := strings.clone_to_cstring(fmt.tprintf("STATE: %v", game.state))
        defer delete(game_state_str)
        rl.DrawText(game_state_str, 0, 120, 20, GREEN)

        pairs_str := strings.clone_to_cstring(fmt.tprintf("PAIRS: %v", game.pairs_to_find))
        defer delete(pairs_str)
        rl.DrawText(pairs_str, 0, 140, 20, GREEN)

        // draw UI after ending the shader mode, so it stays unpixelated.
        rl.DrawRectangle(
            SCREEN_WIDTH, 0,
            WIDTH_UI, SCREEN_HEIGHT,
            BACKGROUND_UI,
        )
        rl.DrawRectangleLinesEx(
            rl.Rectangle{f32(SCREEN_WIDTH), 0, f32(WIDTH_UI), SCREEN_HEIGHT}, 
            OUTLINE_UI, 
            rl.RAYWHITE)
        score_pos := rl.Vector2{610, 20}
        pair_pos := rl.Vector2{610, 80}
        error_pos := rl.Vector2{610, 140}
        wave_time_pos := rl.Vector2{610, 200}
        font_size: f32 = 36
        spacing: f32 = 2
        rl.DrawTextEx(game.font, wave_str, score_pos, font_size, spacing, rl.RAYWHITE)
        rl.DrawTextEx(game.font, num_shapes_str, pair_pos, font_size, spacing, rl.RAYWHITE)
        rl.DrawTextEx(game.font, num_errors_str, error_pos, font_size, spacing, rl.RAYWHITE)
        rl.DrawTextEx(game.font, wave_time_str, wave_time_pos, font_size, spacing, rl.RAYWHITE)
    }
    rl.EndDrawing()
}

draw_lost :: proc(button: Button, game: Game) {
    rl.BeginDrawing()
    rl.ClearBackground(rl.BLACK)
    wave_loss_1_str := strings.clone_to_cstring(fmt.tprintf("WAVE INCOMPLETE"))
    wave_loss_2_str := strings.clone_to_cstring(fmt.tprintf("PAIRS FOUND: %v out of %v", game.score.count_current_pairs, game.pairs_to_find))
    wave_lost_pos_1 := rl.Vector2{200, 300}
    wave_lost_pos_2 := rl.Vector2{120, 380}
    font_size: f32 = 60
    spacing: f32 = 2
    defer delete(wave_loss_1_str)
    defer delete(wave_loss_2_str)
    rl.DrawTextEx(game.font, wave_loss_1_str, wave_lost_pos_1, font_size, spacing, rl.RAYWHITE)
    rl.DrawTextEx(game.font, wave_loss_2_str, wave_lost_pos_2, font_size, spacing, rl.RAYWHITE)
    game_state_str := strings.clone_to_cstring(fmt.tprintf("STATE: %v", game.state))
    defer delete(game_state_str)
    rl.DrawText(game_state_str, 0, 120, 20, GREEN)
    pairs_str := strings.clone_to_cstring(fmt.tprintf("PAIRS: %v", game.pairs_to_find))
    defer delete(pairs_str)
    rl.DrawText(pairs_str, 0, 140, 20, GREEN)
    draw_button(button, game)
    rl.EndDrawing()
}

draw_win :: proc(button: Button, game: Game) {
    rl.BeginDrawing()
    rl.ClearBackground(rl.BLACK)
    win_success_1_str := strings.clone_to_cstring(fmt.tprintf("WAVE COMPLETED"))
    win_success_2_str := strings.clone_to_cstring(fmt.tprintf("PAIRS FOUND: %v out of %v", game.score.count_current_pairs, game.pairs_to_find))

    time_success_str := strings.clone_to_cstring(fmt.tprintf("in %v", game.wave_start_time))
    wave_win_pos_1 := rl.Vector2{200, 300}
    wave_win_pos_2 := rl.Vector2{120, 380}
    font_size: f32 = 60
    spacing: f32 = 2
    defer delete(win_success_1_str)
    defer delete(win_success_2_str)
    defer delete(time_success_str)
    game_state_str := strings.clone_to_cstring(fmt.tprintf("STATE: %v", game.state))
    defer delete(game_state_str)
    rl.DrawText(game_state_str, 0, 120, 20, GREEN)
    pairs_str := strings.clone_to_cstring(fmt.tprintf("PAIRS: %v", game.pairs_to_find))
    defer delete(pairs_str)
    rl.DrawText(pairs_str, 0, 140, 20, GREEN)
    rl.DrawTextEx(game.font, win_success_1_str, wave_win_pos_1, font_size, spacing, rl.RAYWHITE)
    rl.DrawTextEx(game.font, win_success_2_str, wave_win_pos_2, font_size, spacing, rl.RAYWHITE)
    draw_button(button, game)
    rl.EndDrawing()
}

defer_delete_game :: proc(game: ^Game) {
    rl.UpdateMusicStream(game.background_music)
    rl.UpdateMusicStream(game.win_music)
    rl.UnloadTexture(game.render_texture.texture)
    rl.UnloadShader(game.shader)
    defer delete(game.polys)
    defer delete(game.cols_selected)
}