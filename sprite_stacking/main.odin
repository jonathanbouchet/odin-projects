#+feature dynamic-literals
package main

import "core:os"
import "core:mem"
import "core:fmt"
import "core:strings"
import rl "vendor:raylib"

WIDTH :: 800
HEIGHT :: 800
FPS :: 60
// BACKGROUND :: rl.Color{0, 0, 28, 255}
BACKGROUND :: rl.Color{20, 20, 20, 255}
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

    for i in 0..<count {
        path := fmt.tprintf("%s/img_%d.png", directory, i)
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
}

draw_debug :: proc(scale_factor: f32, spread_factor: f32) {
    /*
    various "debug" utils:
    - draw the FPS number
    - draw lines, h and v, representing the mid-screen
    */
	fps_str := strings.clone_to_cstring(fmt.tprintf("FPS: %v", rl.GetFPS()))
    defer delete(fps_str)
    current_params_str := strings.clone_to_cstring(fmt.tprintf("SCALE: %v, SPREAD(px): %v", scale_factor, spread_factor))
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

    // textures: [dynamic]rl.Texture = load_textures_from_directory("assets/car")
    // defer unload_textures(&textures)
    // fmt.printfln("anim: %v", textures[:])

    // sprite_model: Sprite_Model = {
    //     texture = rl.LoadTexture("assets/van.png"),
    //     num_frames = 20,
    //     current_frame = 0,
    //     frame_width = 14,
    //     frame_height = 37,
    //     rotation = 45.0,
    //     rotation_speed = 90,
    //     spread = 4.0,
    //     scale = 4.0,
    // }

    sprite_model: Sprite_Model = {
        texture = rl.LoadTexture("assets/wall_test_slicer_no_rotation.png"),
        num_frames = 31,
        current_frame = 0,
        frame_width = 32,
        frame_height = 32,
        rotation = 45.0,
        rotation_speed = 90,
        spread = 4.0,
        scale = 4.0,
    }

    // sprite_model: Sprite_Model = {
    //     texture = rl.LoadTexture("assets/character_idle_slicer.png"),
    //     num_frames = 29,
    //     current_frame = 0,
    //     frame_width = 110,
    //     frame_height = 96,
    //     rotation = 45.0,
    //     rotation_speed = 90,
    //     spread = 4.0,
    //     scale = 4.0,
    // }

    sprite_model.position = rl.Vector2{
        WIDTH/4, 
        HEIGHT/2
    }

    tree_model: Sprite_Model = {
        texture = rl.LoadTexture("assets/blue_tree.png"),
        num_frames = 43,
        current_frame = 0,
        frame_width = 36,
        frame_height = 36,
        rotation = 45.0,
        rotation_speed = 45,
        spread = 1.0,
        scale = 1.0,
    }

    tree_model.position = rl.Vector2{
        3*WIDTH/4, 
        HEIGHT/2
    }

    spread_factor: f32 = 1.0
    scale_factor: f32 = 1.0

    for !rl.WindowShouldClose() {
        // update
        dt := rl.GetFrameTime()
        sprite_model.rotation += dt * sprite_model.rotation_speed
        tree_model.rotation -= dt * tree_model.rotation_speed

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
            "spread 1",
            "10",
            &spread_factor,
            1.0,
            10.0,
        )

        // render
        rl.BeginDrawing()
        rl.ClearBackground(BACKGROUND)
        // for t, idx in sprite_model.textures{
        // for idx in 0..<sprite_model.num_frames{
        for idx := sprite_model.num_frames; idx > 0; idx -= 1 {
            // src_rect := rl.Rectangle{f32(idx) * sprite_model.frame_width, 0.0, sprite_model.frame_width, sprite_model.frame_height}
            // width := sprite_model.frame_width * sprite_model.scale
            // height := sprite_model.frame_height * sprite_model.scale
            // dest_rect := rl.Rectangle{
            //     sprite_model.position.x - width * 0.5,
            //     sprite_model.position.y - height * 0.5 - f32(idx) * sprite_model.spread,
            //     width,
            //     height,
            // }
            // origin := rl.Vector2{width * 0.5, height * 0.5}
            // rl.DrawTexturePro(
            //     sprite_model.texture,
            //     src_rect,
            //     dest_rect,
            //     origin,
            //     sprite_model.rotation,
            //     rl.RAYWHITE,
            // )
            src_rect := rl.Rectangle{
                0,
                f32(idx-1) * sprite_model.frame_height,
                sprite_model.frame_width,
                sprite_model.frame_height,
            }
            // src_rect := rl.Rectangle{
            //     f32(idx) * sprite_model.frame_width,
            //     0,
            //     sprite_model.frame_width,
            //     sprite_model.frame_height,
            // }
            dest_rect := rl.Rectangle{
                sprite_model.position.x,
                sprite_model.position.y + f32(idx) * spread_factor, 
                sprite_model.frame_width * scale_factor,
                sprite_model.frame_height * scale_factor,
            }
            origin := rl.Vector2{ dest_rect.width/2, dest_rect.height/2 }
            rl.DrawTexturePro(sprite_model.texture, src_rect, dest_rect, origin, sprite_model.rotation, rl.RAYWHITE)
        }
        // tree model
        for idx := tree_model.num_frames; idx > 0; idx -= 1 {
            src_rect := rl.Rectangle{
                0,
                f32(idx-1) * tree_model.frame_height,
                tree_model.frame_width,
                tree_model.frame_height,
            }
            dest_rect := rl.Rectangle{
                tree_model.position.x,
                tree_model.position.y + f32(idx) * spread_factor, 
                tree_model.frame_width * scale_factor,
                tree_model.frame_height * scale_factor,
            }
            origin := rl.Vector2{ dest_rect.width/2, dest_rect.height/2 }
            rl.DrawTexturePro(tree_model.texture, src_rect, dest_rect, origin, tree_model.rotation, rl.RAYWHITE)
        }
        draw_debug(scale_factor, spread_factor)
        rl.EndDrawing()
    }
    rl.CloseWindow()
}