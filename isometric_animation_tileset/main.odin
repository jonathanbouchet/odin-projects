package animation

import "core:os"
import "core:mem"
import "core:fmt"
import rl "vendor:raylib"
import "core:encoding/json"

WIDTH :: 400
HEIGHT :: 400
TEXTURE_WIDTH :: 64
ANIM_SPEED_FACTOR :: 4
ICON_WIDTH :: 20
BACKGROUND :: rl.Color{20, 20, 20, 255}
GREEN :: rl.Color{57, 255, 20, 255}

Frames_Data :: struct {
    scorpion_walk: cstring,
    hoverbike_fly: cstring,
    brawler_run: cstring,
}

Animation_name :: enum {
    IDLE,
    RUN,
    IDLE_SHADOW,
    RUN_SHADOW,
}

Animation :: struct {
    texture: rl.Texture2D,
    num_frames: int,
    frame_timer: f32,
    current_frame: int,
    frame_length: f32,
    frame_width: f32,
    frame_height: f32,
    name: Animation_name,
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

draw :: proc(a: Animation, row_anim: i32, pos: rl.Vector2, origin: rl.Vector2, dest_scale_factor: f32, flip: bool){
    // this draws a part of a texture
    source := rl.Rectangle{
        x=f32(a.current_frame) * a.frame_width,
        y=f32(row_anim)*a.frame_width, // TO DO: should be a parameter that points to the row in te tilesheet, i.e. a given direction
        // so it needs a mapping {"S": 0, "SW":1} then points to texture_width * mapping["S"]
        width=a.frame_width,
        height=a.frame_height,
    }
  
    if flip {
        source.width = -source.width
    }

    dest := rl.Rectangle{
        x=pos.x,
        y=pos.y,
        width=a.frame_width * dest_scale_factor,
        height=a.frame_height * dest_scale_factor,
    }
    rl.DrawTexturePro(a.texture, source, dest, origin, 0 , rl.RAYWHITE)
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
    defer delete(data.scorpion_walk)
    defer delete(data.hoverbike_fly)
    defer delete(data.brawler_run)
    fmt.printfln("data: %v", data)

    texture := rl.LoadTexture(data.brawler_run)
    defer rl.UnloadTexture(texture)
    scale_factor: f32= 2.0
    // dest := rl.Vector2{f32(WIDTH/2 - scale_factor*TEXTURE_WIDTH/2), f32(HEIGHT/2 - scale_factor*TEXTURE_WIDTH/2), }
    rotation :f32 = 0
    origin := rl.Vector2{0, 0}

    south_anim := Animation{
        texture=texture,
        num_frames=10,
        current_frame=0,
        frame_length=f32(0.1),
        frame_width = TEXTURE_WIDTH,
        frame_height = TEXTURE_WIDTH,
        name = .IDLE_SHADOW,
    }

    button_up: cstring = "#81#ICON_BOX_TOP"
    button_up_right: cstring = "#82#ICON_BOX_TOP_RIGHT"
    button_right: cstring = "#83#ICON_BOX_RIGHT"
    button_bottom_right: cstring = "#84#ICON_BOX_BOTTOM_RIGHT"
    button_down: cstring = "#85#ICON_BOX_BOTTOM"
    button_bottom_left: cstring = "#86#ICON_BOX_BOTTOM_LEFT"
    button_left: cstring = "#87#ICON_BOX_LEFT"
    button_up_left: cstring = "#88#ICON_BOX_TOP_LEFT"
    button_center : cstring = "#152#ICON_DEMON"

    directions:= make(map[string]i32)
    defer delete(directions)
    directions["S"]= 0
    directions["SW"]= 1
    directions["W"]= 2
    directions["NW"]= 3
    directions["N"]= 4
    directions["NE"]= 5
    directions["E"]= 6
    directions["SE"]= 7

    current_direction: i32 = 0
    anim_speed: f32 = 1.0
    scale_factor_ui: f32 = 1.0
    dest : rl.Vector2
    
    for !rl.WindowShouldClose(){
        //update
        dt := rl.GetFrameTime()
        rl.GuiSlider(
            rl.Rectangle{120, 50, 80, 10},
            "0+",
            "4",
            &anim_speed,
            0.2,
            4.0,
        )
        rl.GuiSlider(
            rl.Rectangle{120, 70, 80, 10},
            "0+",
            "4",
            &scale_factor_ui,
            0.2,
            4.0,
        )
        dest := rl.Vector2{f32(WIDTH/2 - scale_factor_ui*TEXTURE_WIDTH/2), f32(HEIGHT/2 - scale_factor_ui*TEXTURE_WIDTH/2), }
        update_animation(&south_anim, anim_speed, dt)

        // raylib gui
        if rl.GuiButton(rl.Rectangle{50, 50, ICON_WIDTH, ICON_WIDTH}, button_up){
            fmt.printfln("button up clicked")
            current_direction = 4
        }
        if rl.GuiButton(rl.Rectangle{70, 70, ICON_WIDTH, ICON_WIDTH}, button_right){
            fmt.printfln("button right clicked")
            current_direction = 6
        }
        if rl.GuiButton(rl.Rectangle{50, 90, ICON_WIDTH, ICON_WIDTH}, button_down){
            fmt.printfln("button down clicked")
            current_direction = 0
        }
        if rl.GuiButton(rl.Rectangle{30, 70, ICON_WIDTH, ICON_WIDTH}, button_left){
            fmt.printfln("button left clicked")
            current_direction = 2
        }
        if rl.GuiButton(rl.Rectangle{70, 50, ICON_WIDTH, ICON_WIDTH}, button_up_right){
            fmt.printfln("button up right clicked")
            current_direction = 5
        }
        if rl.GuiButton(rl.Rectangle{70, 90, ICON_WIDTH, ICON_WIDTH}, button_bottom_right){
            fmt.printfln("button bottom right clicked")
            current_direction = 7
        }
        if rl.GuiButton(rl.Rectangle{30, 90, ICON_WIDTH, ICON_WIDTH}, button_bottom_left){
            fmt.printfln("button bottom left clicked")
            current_direction = 1
        }
        if rl.GuiButton(rl.Rectangle{30, 50, ICON_WIDTH, ICON_WIDTH}, button_up_left){
            fmt.printfln("button up left clicked")
            current_direction = 3
        }
        if rl.GuiButton(rl.Rectangle{50, 70, ICON_WIDTH, ICON_WIDTH}, button_center){
            fmt.printfln("button center clicked")
        }

        //render
        rl.BeginDrawing()
        rl.ClearBackground(BACKGROUND)
        draw(south_anim, current_direction, dest, origin, scale_factor_ui, false)
        draw_debug()
        rl.EndDrawing()
    }
}