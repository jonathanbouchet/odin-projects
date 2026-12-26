package main

import "core:fmt"
import "core:math"
import rl "vendor:raylib"
import rlgl "vendor:raylib/rlgl"

Track :: struct {
    textureId: u32,
    centerline: [POINT_COUNT][2]f32,
    left:  [POINT_COUNT]rl.Vector2,
    right: [POINT_COUNT]rl.Vector2,
}

generate_track :: proc() -> Track {
    t: Track
    /* 
    1. create track layout (ellipse) and interpolate a Smooth Curve
    2. UV Mapping: Assign texture coordinates (u from 0.0 to 1.0 across the width of the road, v incrementing based on distance traveled along the spline).
    3. issue: each quad calculates its own nx, ny -> neighboring quads use slightly different left/right edge positions at their shared centerline point, leaving tiny wedges between them.
    4. fix: calculate one pair of road-edge points per centerline point, using the direction from the previous point to the next. Then each quad reuses the exact same edge points as its neighbor
    */

    // Make an oval centerline: these points describe the MIDDLE of the road.
    for i in 0..<POINT_COUNT {
        angle: f32 = f32(math.PI) * 2 * f32(i) / POINT_COUNT
        t.centerline[i] = [2]f32 {
            300.0 + math.cos(angle) * 200.0,
            300.0 + math.sin(angle) * 120.0,
        }
    }

    // t.left:  [POINT_COUNT]rl.Vector2
    // t.right: [POINT_COUNT]rl.Vector2

    // For every pair of neighboring centerline points, draw a road section.
    // The modulo (%) connects the last section back to the first.

    for i in 0..<POINT_COUNT {
        prev := (i + POINT_COUNT - 1) % POINT_COUNT
        next := (i + 1) % POINT_COUNT

        dx := t.centerline[next].x - t.centerline[prev].x
        dy := t.centerline[next].y - t.centerline[prev].y

        length := math.sqrt_f32(dx*dx + dy*dy)
        // fmt.printfln("length :%v", length)

        nx := -dy / length
        ny :=  dx / length

        t.left[i] = rl.Vector2{
            t.centerline[i].x + nx * ROAD_HALF_WIDTH,
            t.centerline[i].y + ny * ROAD_HALF_WIDTH,
        }
        t.right[i] = rl.Vector2{
            t.centerline[i].x - nx * ROAD_HALF_WIDTH,
            t.centerline[i].y - ny * ROAD_HALF_WIDTH,
        }
    }
    return t
}

draw_track :: proc(track: Track) {
    for i in 0..<POINT_COUNT {
        next := (i + 1) % POINT_COUNT

        rlgl.SetTexture(track.textureId)
        rlgl.Begin(rlgl.QUADS)
        rlgl.Color4ub(255, 255, 255, 255)
        // UVs mapping
        rlgl.TexCoord2f(0.0, 0.0); rlgl.Vertex2f(track.left[i].x, track.left[i].y)
        rlgl.TexCoord2f(0.0, 1.0); rlgl.Vertex2f(track.left[next].x, track.left[next].y)
        rlgl.TexCoord2f(1.0, 1.0); rlgl.Vertex2f(track.right[next].x, track.right[next].y)
        rlgl.TexCoord2f(1.0, 0.0); rlgl.Vertex2f(track.right[i].x, track.right[i].y)

        rlgl.End()
        rlgl.SetTexture(0)
    }
}