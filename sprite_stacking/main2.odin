package main2

import "core:mem"
import "core:fmt"
import "core:strings"
import rl "vendor:raylib"

WIDTH :: 600
HEIGHT :: 600
FPS :: 60
// BACKGROUND :: rl.Color{0, 0, 28, 255}
BACKGROUND :: rl.Color{20, 20, 20, 255}
GREEN :: rl.Color{57, 255, 20, 255}


Animation :: struct {
    texture: rl.Texture2D,
    num_frames: int,
    frame_timer: f32,
    current_frame: int,
    frame_length: f32,
    frame_width: f32,
    frame_height: f32,
    position: rl.Vector2,
}

update_animation :: proc(a: ^Animation, anim_speed_factor: f32, dt: f32){
    a.frame_timer += dt * anim_speed_factor
        if a.frame_timer > a.frame_length {
            a.current_frame += 1
            a.frame_timer = 0
            if a.current_frame >= a.num_frames {
                a.current_frame = 0
            }
        }
}

draw :: proc(a: Animation, dest_scale_factor: f32, flip: bool){
    // this draws a part of a texture
    source := rl.Rectangle{
        x=f32(0.0),
        y=f32(a.current_frame)*a.frame_height, 
        width=a.frame_width,
        height=a.frame_height,
    }
  
    if flip {
        source.width = -source.width
    }

    dest := rl.Rectangle{
        x=a.position.x,
        y=a.position.y,
        width=a.frame_width * dest_scale_factor,
        height=a.frame_height * dest_scale_factor,
    }
    origin := rl.Vector2{ dest.width/2, dest.height/2 }
    rl.DrawTexturePro(a.texture, source, dest, origin, 0 , rl.RAYWHITE)
}

draw_debug :: proc(scale_factor: f32, speed_factor: f32) {
    /*
    various "debug" utils:
    - draw the FPS number
    - draw lines, h and v, representing the mid-screen
    */
	fps_str := strings.clone_to_cstring(fmt.tprintf("FPS: %v", rl.GetFPS()))
    defer delete(fps_str)
    current_params_str := strings.clone_to_cstring(fmt.tprintf("SCALE: %v, SPEED: %v", scale_factor, speed_factor))
    defer delete(current_params_str)
	rl.DrawText(fps_str, 0, 0, 20, GREEN)
    rl.DrawText(current_params_str, 0, 20, 20, GREEN)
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

   anim := Animation{
        texture=rl.LoadTexture("assets/wall_test_slicer.png"),
        num_frames=36,
        current_frame=0,
        frame_length=f32(0.1),
        frame_width = 46,
        frame_height = 79,
        position = {WIDTH/2, HEIGHT/2},
    }

    speed_factor: f32 = 1.0
    scale_factor: f32 = 1.0

    for !rl.WindowShouldClose() {
        // update
        dt := rl.GetFrameTime()

        rl.GuiSlider(
            rl.Rectangle{120, 50, 80, 10},
            "scale 1",
            "10",
            &scale_factor,
            1,
            10.0,
        )
        rl.GuiSlider(
            rl.Rectangle{120, 70, 80, 10},
            "speed 1",
            "10",
            &speed_factor,
            1.0,
            10.0,
        )
        update_animation(&anim, speed_factor, dt)

        // render
        rl.BeginDrawing()
        rl.ClearBackground(BACKGROUND)
        draw(anim, scale_factor, false)
        draw_debug(scale_factor, speed_factor)
        rl.EndDrawing()
    }
    rl.CloseWindow()
}