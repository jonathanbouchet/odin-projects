package main

import "core:mem"
import "core:fmt"
import "core:strings"
import rl "vendor:raylib"

WIDTH :: 600
HEIGHT :: 600
FPS :: 60
BLACK :: rl.Color{20, 20, 20, 255}
BLUE :: rl.Color{0, 0, 28, 255}
GREEN :: rl.Color{57, 255, 20, 255}
POINT_COUNT :: 50
ROAD_HALF_WIDTH :: 32 // -> 64px/2

draw_debug :: proc(game: Game) {
    /*
    various "debug" utils:
    - draw the FPS number
    - draw lines, h and v, representing the mid-screen
    */
	fps_str := strings.clone_to_cstring(fmt.tprintf("FPS: %v", rl.GetFPS()))
    defer delete(fps_str)
    game_state_str := strings.clone_to_cstring(fmt.tprintf("STATE: %v", game.state))
    defer delete(game_state_str)
    start_button_str := strings.clone_to_cstring(fmt.tprintf("START BUTTON: %v", game.ui.start_button.state))
    defer delete(start_button_str)
    settings_button_str := strings.clone_to_cstring(fmt.tprintf("SETTINGS BUTTON: %v", game.ui.settings_button.state))
    defer delete(settings_button_str)
    settings_to_title_button_str := strings.clone_to_cstring(fmt.tprintf("BACK TITLE BUTTON: %v", game.ui.settings_to_title_button.state))
    defer delete(settings_to_title_button_str)
    music_volume_str := strings.clone_to_cstring(fmt.tprintf("MUSIC VOLUME: %v", game.background_music_volume))
    defer delete(music_volume_str)
	rl.DrawText(fps_str, 0, 0, 10, GREEN)
    rl.DrawText(game_state_str, 0, 10, 10, GREEN)
    rl.DrawText(start_button_str, 0, 20, 10, GREEN)
    rl.DrawText(settings_button_str, 0, 30, 10, GREEN)
    rl.DrawText(settings_to_title_button_str, 0, 40, 10, GREEN)
    rl.DrawText(music_volume_str, 0, 50, 10, GREEN)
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
    rl.InitWindow(WIDTH, HEIGHT, "tiny car")
    rl.SetTargetFPS(FPS)
    rl.InitAudioDevice()

    // loading main assets
    shader := rl.LoadShader("", "assets/shaders/bloom.fs")
    defer rl.UnloadShader(shader)
    render_texture := rl.LoadRenderTexture(rl.GetScreenWidth(), rl.GetScreenHeight())
    font := rl.LoadFont("assets/fonts/bytebounce.medium.ttf")
    defer rl.UnloadFont(font)

    // loading game entity assets
    tile_texture := rl.LoadTexture("assets/textures/road_tile_64x64.png")
    defer rl.UnloadTexture(tile_texture)
    car_texture := rl.LoadTexture("assets/textures/YellowCar.png")
    defer rl.UnloadTexture(car_texture)
    flower_texture := rl.LoadTexture("assets/textures/flower.png")
    defer rl.UnloadTexture(flower_texture)

    // create entity
    track: Track = generate_track()
    track.textureId = tile_texture.id

    model: Sprite_Model = {
        texture = car_texture,
        num_frames = 8,
        current_frame = 0,
        frame_width = 16,
        frame_height = 16,
        rotation = 45.0,
        rotation_speed = 45,
        spread = 3.0,
        scale = 3.0,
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

    flower := Entity {
        position = rl.Vector2{WIDTH/2, HEIGHT/2},
        texture = flower_texture,
    }

    props: [dynamic]Entity
    defer delete((props))
    append(&props, flower)

    // UI
    start_button := Button{
        position = [2]f32{230.0, 300.0}, 
        text = "START",
        font_size = 40.0,
        spacing = 1.0,
        text_color = rl.RAYWHITE,
        text_color_hover = BLUE,
        state = .ACTIVE,
    }

    settings_button := Button{
        position = [2]f32{230.0, 350.0}, 
        text = "SETTINGS",
        font_size = 40.0,
        spacing = 1.0,
        text_color = rl.RAYWHITE,
        text_color_hover = BLUE,
        state = .ACTIVE,
    }

    settings_to_title_button := Button{
        position = [2]f32{150.0, 400.0}, 
        text = "BACK TO TITLE",
        font_size = 40.0,
        spacing = 1.0,
        text_color = rl.RAYWHITE,
        text_color_hover = BLUE,
        state = .ACTIVE,
    }

    settings_music_volume_neg := Button{
        position = [2]f32{400.0, 200.0}, 
        text = "-",
        font_size = 80.0,
        spacing = 1.0,
        text_color = rl.RAYWHITE,
        text_color_hover = BLUE,
        state = .ACTIVE,
    }

    settings_music_volume_pos := Button{
        position = [2]f32{500.0, 200.0}, 
        text = "+",
        font_size = 80.0,
        spacing = 1.0,
        text_color = rl.RAYWHITE,
        text_color_hover = BLUE,
        state = .ACTIVE,
    }

    // settings_music_play_button := Button2{
    //     b = {
    //         position = [2]f32{100.0, 500.0}, 
    //         text = "PLAY",
    //         font_size = 40.0,
    //         spacing = 1.0,
    //         text_color = rl.RAYWHITE,
    //         text_color_hover = BLUE,
    //         state = .ACTIVE,
    //     },
    //     current_text = "PLAY",
    //     text_clicked = "STOP"
    // }

    // h := Button(settings_music_play_button)
    // fmt.printfln("button2: %v, cast to Button: %v", settings_music_play_button, h)

    // buttons: map[string]Button
    buttons: [BUTTON_ID]Button
    // buttons["start_button"] = start_button
    // buttons["settings_button"] = settings_button
    // buttons["settings_to_title_button"] = settings_to_title_button
    // buttons["settings_music_volume_neg"] = settings_music_volume_neg
    // buttons["settings_music_volume_pos"] = settings_music_volume_pos
    buttons[.start_button] = start_button
    buttons[.settings_button] = settings_button
    buttons[.settings_to_title_button] = settings_to_title_button
    buttons[.settings_music_volume_neg] = settings_music_volume_neg
    buttons[.settings_music_volume_pos] = settings_music_volume_pos

    ui := Ui_Main {
        buttons = buttons,
        start_button = start_button,
        settings_button = settings_button,
        settings_to_title_button = settings_to_title_button,
        settings_music_volume_neg = settings_music_volume_neg,
        settings_music_volume_pos = settings_music_volume_pos,
        font = font,
    }

    // bind entities to game
    game := Game{
        title = "Tiny Car",
        car = car,
        track = track,
        props = props,
        ui = ui,
        state = .TITLE,
        render_texture = render_texture,
        shader = shader,
        background_music = rl.LoadMusicStream("assets/sound/cute_bossa_nova.ogg"),
        sound_effect = rl.LoadMusicStream("assets/sound/car_passby_1.wav"),
        background_music_volume = 5,
        play_music = true,
        debug = true,
    }

    rl.PlayMusicStream(game.background_music)
	rl.SetMusicVolume(game.background_music, f32(game.background_music_volume) / 10.0)

    for !rl.WindowShouldClose() {
        // update
        update_state(&game)
        if game.debug {
            draw_debug(game)
        }
    }
    rl.CloseAudioDevice()
    rl.CloseWindow()
}