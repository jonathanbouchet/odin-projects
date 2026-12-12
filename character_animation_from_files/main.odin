package main

import "core:os"
import "core:mem"
import "core:fmt"
import "core:strings"
import rl "vendor:raylib"

WIDTH :: 600
HEIGHT :: 600
FPS :: 60
BACKGROUND :: rl.Color{0, 0, 28, 255}
// BACKGROUND :: rl.Color{15, 15, 15, 255}
// BACKGROUND :: rl.Color{ 150, 190, 220, 255 }

draw_debug :: proc() {
    rl.DrawFPS(0, 0)
    rl.DrawLineV(rl.Vector2{0, HEIGHT/2}, {WIDTH, HEIGHT/2}, rl.Color{57, 255, 20, 255})
    rl.DrawLineV(rl.Vector2{WIDTH/2, 0}, {WIDTH/2, HEIGHT}, rl.Color{57, 255, 20, 255})
}

main :: proc() {
    tracking: mem.Tracking_Allocator
    mem.tracking_allocator_init(&tracking, context.allocator)
    context.allocator = mem.tracking_allocator(&tracking)

    defer {
        fmt.printfln(
            "Current memory: %d bytes, peak memory: %d bytes",
            tracking.current_memory_allocated,
            tracking.peak_memory_allocated,
        )

        if len(tracking.allocation_map) > 0 {
            fmt.eprintln("Unfreed allocations:")

            for _, entry in tracking.allocation_map {
                fmt.eprintf(
                    "- %d bytes @ %v\n",
                    entry.size,
                    entry.location,
                )
            }
        }

        mem.tracking_allocator_destroy(&tracking)
    }
    rl.InitWindow(WIDTH, HEIGHT, "character animation")
    defer rl.CloseWindow()
    rl.SetTargetFPS(FPS)

    // Open the directory handle
    directory := "assets/player/idle"
    dir_handle, open_err := os.open(directory)
    if open_err != nil {
        fmt.eprintln("Failed to open directory:", open_err)
        return
    }
    defer os.close(dir_handle)

    // Read all contents (-1 tells it to read everything)
    file_infos, read_err := os.read_dir(dir_handle, -1, context.temp_allocator)
    if read_err != nil {
        fmt.eprintln("Failed to read directory:", read_err)
        return
    }
    defer os.file_info_slice_delete(file_infos, context.temp_allocator) // Free allocated slice memory

    // This assumes the directory contains only the animation PNG files.
    count := len(file_infos)

    fmt.printfln("Number of files: %d", count)
    textures_data:= make([dynamic]rl.Texture, 0, count)
    textures:= make(map[string][dynamic]rl.Texture)

    for i in 0..<count {
        path := fmt.tprintf("%s/%d.png", directory, i)
        path_cstring := strings.clone_to_cstring(path)
        texture := rl.LoadTexture(path_cstring)
        delete(path_cstring)
        append(&textures_data, texture)
    }

    textures["idle"] = textures_data

    for key, value in textures {
        fmt.printfln("key: %v, value: %v", key, value)
    }

    delete(textures_data)
    delete(textures)

    // player
    player := Player{position = {WIDTH/2, HEIGHT/2}, speed = 20, state = .IDLE}

    for !rl.WindowShouldClose() {
        // update
        // render
        rl.BeginDrawing(); defer rl.EndDrawing()
        rl.ClearBackground(BACKGROUND)
        draw_debug()
    }
}