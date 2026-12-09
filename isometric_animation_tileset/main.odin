package animation

import "core:os"
import "core:mem"
import "core:fmt"
import rl "vendor:raylib"
import "core:encoding/json"

WIDTH :: 600
HEIGHT :: 600
BACKGROUND :: rl.Color{20, 20, 20, 255}
GREEN :: rl.Color{57, 255, 20, 255}

Frames_Data :: struct {
    idle_shadow: string,
    idle: string,
    walk: string,
    walk_shadow: string,
}

read_input_data :: proc(filepath: string, $T: typeid) -> T {
    // as a temporary allocation, use the temp_allocator
    input_data, ok := os.read_entire_file(filepath, context.temp_allocator)
    if ok != nil {
        fmt.eprintln("Failed to read file.")
        return T{}
	}
    // deleting the memory allocated to read the file
    defer free_all(context.temp_allocator)

	data: T
	err := json.unmarshal(input_data, &data)
	if err != nil {
		fmt.eprintln("Parsing error:", err)
        return T{}
	}
    return data
}

draw_debug :: proc() {
    /*
    various "debug" utils:
    - draw the FPS number
    - draw lines, h and v, representing the mid-screen
    */
    rl.DrawFPS(0, 0)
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
    rl.InitWindow(WIDTH, HEIGHT, "isometric animation")
    defer rl.CloseWindow()
    rl.SetTargetFPS(60)

    data := read_input_data("frames.json", Frames_Data)
    fmt.println(typeid_of(type_of(data))) 
    fmt.printfln("data: %v", data)

    src := rl.Rectangle{0, 0, 128, 128}
    dest := rl.Rectangle{WIDTH/2, HEIGHT/2, 128, 128}
    
    for !rl.WindowShouldClose(){
        //update

        //render
        rl.BeginDrawing()
        rl.ClearBackground(BACKGROUND)
        src:= rl.Rectangle{0, 0, 128, 128}
        draw_debug()
        rl.EndDrawing()
    }
}