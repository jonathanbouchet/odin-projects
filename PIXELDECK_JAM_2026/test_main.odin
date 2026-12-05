package test_main

import "core:os"
import "core:strings"
import "core:mem"
import "core:fmt"
import "core:math/rand"
import rl "vendor:raylib"
import "core:slice"
import "core:log"

FULL_SCREEN_WIDTH :: 800
WIDTH_UI:: 200
SCREEN_WIDTH :: 600
SCREEN_HEIGHT :: 600
OUTLINE_UI :: 4
BACKGROUND_GAME :: rl.Color{ 20, 20, 20, 255 }
BACKGROUND_UI :: rl.Color{46, 34, 47, 255}
BORDER_UI :: rl.RAYWHITE
GREEN :: rl.Color{57, 255, 20, 255}
MIN_SIZE :: 30
MAX_SIZE :: 35

BUTTON_STATE :: enum{
	ACTIVE,
	PRESSED,
}

Button :: struct {
    position: rl.Vector2,
    textures: [2]rl.Texture2D,
    rotation: f32,
    scale: f32,
    state_changed: bool,
	state: BUTTON_STATE,
}

button_rect :: proc(b: Button) -> rl.Rectangle {
    /* 
    - return the Rectangle associated to that button
    - used for check if mouse has clicked the button
    */
    return rl.Rectangle{b.position.x, b.position.y, f32(b.textures[0].width), f32(b.textures[0].height)}
}

update_button :: proc(b: ^Button) {
    // update mouse state if clicked
    if rl.CheckCollisionPointRec(rl.GetMousePosition(), button_rect(b^)) && rl.IsMouseButtonPressed(.LEFT) {
        b.state_changed = !b.state_changed
		if b.state == .ACTIVE{
			b.state = .PRESSED
		} else {
			b.state = .ACTIVE
		}
        fmt.printfln("current state: %v", b.state_changed)
    }
}

draw_button :: proc(b: Button) {
    current_texture: rl.Texture
    if b.state_changed {
        current_texture = b.textures[1]
    } else {
        current_texture = b.textures[0]
    }
    rl.DrawTextureEx(current_texture, b.position, b.rotation, b.scale, rl.RAYWHITE)
}

Shape :: struct {
    id: i32,
    position: rl.Vector2,
    side: i32,
    color: rl.Color,
    color2: rl.Color,
    current_color: rl.Color,
    radius: f32,
    rotation: f32,
    rotation_speed: f32,
    is_dragging: bool,
    is_selected: bool,
    state_changed: bool,
	state: BUTTON_STATE,
}

main :: proc() {
    // Track allocations made through context.allocator.
    tracking: mem.Tracking_Allocator
    mem.tracking_allocator_init(&tracking, context.allocator)

    // Any allocation using context.allocator is now tracked.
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

    handle, err := os.open("log.txt", {.Create, .Trunc, .Read, .Write })
    assert(err == nil, "Failed to open log file")

    file_logger := log.create_file_logger(handle)
    defer log.destroy_file_logger(file_logger)

    console_logger := log.create_console_logger()
	defer log.destroy_console_logger(console_logger)

    multi_logger := log.create_multi_logger(console_logger, file_logger)
	defer log.destroy_multi_logger(multi_logger)
    context.logger = multi_logger

    log.info("Program started")

    rl.InitWindow(FULL_SCREEN_WIDTH, SCREEN_HEIGHT, "Raylib shader")
    defer rl.CloseWindow()
    rl.SetTargetFPS(60)

    shader := rl.LoadShader("", "pixelizer.fs")
    defer rl.UnloadShader(shader)

    render_texture := rl.LoadRenderTexture(SCREEN_WIDTH, SCREEN_HEIGHT)
    defer rl.UnloadTexture(render_texture.texture)

    ui_texture := rl.LoadRenderTexture(WIDTH_UI, SCREEN_HEIGHT)
    defer rl.UnloadTexture(ui_texture.texture)

    polys: [dynamic]Shape
    defer delete(polys)

    append(&polys, Shape{
        id = 0,
        position = rl.Vector2{
                    rand.float32_range(MIN_SIZE, f32(SCREEN_WIDTH) - MIN_SIZE),
                    rand.float32_range(MIN_SIZE, f32(SCREEN_HEIGHT) - MIN_SIZE),
                },
        side = rand.int32_range(3, 8),
        color = rl.Color{u8(rand.uint32_max(255)),u8(rand.uint32_max(255)),u8(rand.uint32_max(255)), 255},
        color2 = rl.Color{u8(rand.uint32_max(255)),u8(rand.uint32_max(255)),u8(rand.uint32_max(255)), 255},
        radius = rand.float32_range(MIN_SIZE, MAX_SIZE),
        rotation_speed = 180,
    })

    polys[0].current_color = polys[0].color
    
    for poly in polys{
        log.infof("x: %v, y: %v", poly.position[0], poly.position[1])
    }

    font := rl.LoadFontEx("pixantiqua.ttf", 24, nil, 0)

    button := Button{
		position = rl.Vector2{SCREEN_WIDTH + 10, 100},
		textures = [2]rl.Texture2D{
			rl.LoadTexture("Button_Blue.png"), 
			rl.LoadTexture("Button_Blue_Pressed.png"),
		},
		rotation = 0,
		scale = 1.0,
		state = .ACTIVE,
	}
    
    // Main game loop
    for !rl.WindowShouldClose() {
        // update 
        dt := rl.GetFrameTime()

        // render the game into its off-screen texture.
        rl.BeginTextureMode(render_texture)
        rl.ClearBackground(BACKGROUND_GAME)

        update_button(&button)

        for &sh in polys {
            if rl.CheckCollisionPointCircle(rl.GetMousePosition(), sh.position, sh.radius) && rl.IsMouseButtonPressed(.LEFT) {
                sh.state_changed = !sh.state_changed
                if sh.state == .ACTIVE{
                    sh.current_color = sh.color2
                    sh.state = .PRESSED
                } else {
                    sh.current_color = sh.color
                    sh.state = .ACTIVE
                }
            }
        }
        for &sh in polys {
            sh.rotation += dt * sh.rotation_speed
            rl.DrawPoly(sh.position, sh.side, sh.radius, sh.rotation, sh.current_color)
        }
        rl.EndTextureMode()

        // Draw the window: clear it, then draw the game through the shader.
        rl.BeginDrawing()
        rl.ClearBackground(BACKGROUND_UI)

        rl.BeginShaderMode(shader)
        rl.DrawTextureRec(
            render_texture.texture,
            rl.Rectangle{0, 0, f32(SCREEN_WIDTH), -f32(SCREEN_HEIGHT)},
            rl.Vector2{0, 0},
            rl.WHITE,
        )
        rl.EndShaderMode()

        // draw UI after ending the shader mode, so it stays unpixelated.
        rl.DrawRectangle(
            SCREEN_WIDTH, 0,
            WIDTH_UI, SCREEN_HEIGHT,
            BACKGROUND_UI,
        )
        rl.DrawRectangleLinesEx(
            rl.Rectangle{f32(SCREEN_WIDTH), 0, f32(WIDTH_UI), f32(SCREEN_HEIGHT)},
            f32(OUTLINE_UI),
            BORDER_UI,
        )

        rl.DrawFPS(0, 0)
        score_pos := rl.Vector2{620, 20}
        button_pos := rl.Vector2{620, 40}
        font_size: f32 = 20
        spacing: f32 = 2
        {
        clicked_str := strings.clone_to_cstring(fmt.tprintf("SHAPE: %v", polys[0].state))
        defer delete(clicked_str)
        rl.DrawTextEx(font, clicked_str, score_pos, font_size, spacing, rl.DARKGRAY)

        button_str := strings.clone_to_cstring(fmt.tprintf("button: %v", button.state))
        defer delete(button_str)
        rl.DrawTextEx(font, button_str, button_pos, font_size, spacing, rl.DARKGRAY)
        }
        draw_button(button)
        rl.EndDrawing()
    }
}