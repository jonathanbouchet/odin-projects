#+feature dynamic-literals
package main

import "core:os"
import "core:mem"
import "core:fmt"
import "core:math"
import "core:strings"
import rl "vendor:raylib"

WIDTH :: 600
HEIGHT :: 600
FPS :: 60
BACKGROUND :: rl.Color{0, 0, 28, 255}
GREEN :: rl.Color{57, 255, 20, 255}


load_textures_from_directory :: proc(directory: string) -> [dynamic]rl.Texture {
    dir_handle, open_err := os.open(directory)
    if open_err != nil {
        fmt.eprintln("Failed to open directory:", open_err)
        // TO DO: return empty
        // return
    }
    defer os.close(dir_handle)

    // Read all contents (-1 tells it to read everything)
    file_infos, read_err := os.read_dir(dir_handle, -1, context.temp_allocator)
    if read_err != nil {
        fmt.eprintln("Failed to read directory:", read_err)
        // TO DO: return empty or multiple type
        // return
    }
    defer os.file_info_slice_delete(file_infos, context.temp_allocator) // Free allocated slice memory

    // This assumes the directory contains only the animation PNG files.
    count := len(file_infos)

    fmt.printfln("Number of files: %d", count)
    textures_data:= make([dynamic]rl.Texture, 0, count)

    for i in 1..<count {
        path := fmt.tprintf("%s/bubble-%d.png", directory, i)
        path_cstring := strings.clone_to_cstring(path)
        texture := rl.LoadTexture(path_cstring)
        delete(path_cstring)
        append(&textures_data, texture)
    }

    return textures_data
}

unload_textures :: proc(textures: ^[dynamic]rl.Texture) {
		for texture in textures {
			rl.UnloadTexture(texture)
	}
	delete(textures^)
}

Animation :: struct {
    textures: [dynamic]rl.Texture2D,
    num_frames: int,
    frame_timer: f32,
    frame_length: f32,
    current_frame: int,
    frame_width: f32,
    frame_height: f32,
    speed_factor: f32,
}

update_animation :: proc(a: ^Animation, dt: f32){
    a.frame_timer += dt * a.speed_factor
        if a.frame_timer > a.frame_length {
            a.current_frame += 1
            a.frame_timer = 0
            if a.current_frame >= a.num_frames {
                a.current_frame = 0
            }
        }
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

    anim: [dynamic]rl.Texture = load_textures_from_directory("asset/bubble")
    defer unload_textures(&anim)
    fmt.printfln("anim: %v", anim)

    animation: Animation = {
        textures = anim,
        num_frames = len(anim),
        frame_timer = 0,
        frame_length = 0.1,
        current_frame = 0,
        frame_width = 64,
        frame_height = 64,
        speed_factor = 1,
    }

    anim_pos:= rl.Vector2{WIDTH/2 - 128/2, HEIGHT/2 - 128/2}

    for !rl.WindowShouldClose() {
        // update
        dt := rl.GetFrameTime()
        update_animation(&animation, dt)

        // render
        rl.BeginDrawing()
        rl.ClearBackground(BACKGROUND)
        rl.DrawTextureEx(animation.textures[animation.current_frame], anim_pos , 0, 2, rl.RAYWHITE)
        rl.EndDrawing()
    }
    rl.CloseWindow()
}