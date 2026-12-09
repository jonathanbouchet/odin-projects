## what it is ?

- this script is to demo how to apply 2 shaders on 2d textures
- as for a single shader, the steps are:
    1. open `TextureMode` and render the target texture (likely the screen size) and draw the object
    2. close `TextureMode` and open `ShaderMode`
    3. aaply the shader on the texture
    4. close `TextureMode

```odin
// example rendering with 1 shader
rl.BeginDrawing()
rl.BeginTextureMode(render_texture)
rl.ClearBackground({ 20, 20, 20, 255 })
rl.DrawRectanglePro(rl.Rectangle{100, 100, 50, 50}, rl.Vector2{0, 0}, 45,rl.YELLOW)
rl.DrawRectangleRec({200, 150, 100, 100}, rl.BLUE)
rl.DrawRectangleRec({400, 350, 5, 10}, rl.PINK)
rl.DrawPoly({400, 400}, 5, 50, 0, rl.GREEN)
rl.EndTextureMode()

rl.BeginShaderMode(shader)
rl.DrawTextureRec(render_texture.texture, rl.Rectangle{0,0, 600, -600}, rl.Vector2{0, 0},rl.WHITE)
rl.EndShaderMode()

rl.EndDrawing()
```

- for 2 shaders, the steps are similar it requires 2 passes
- the difference is an intermediate step where the ouput of the first rendering (`TextureMode`) is the input of the second shader

```odin
// pass 1: Pixelize target1 -> target2
rl.BeginTextureMode(target2)
rl.ClearBackground(rl.BLANK)
rl.BeginShaderMode(bloom_shader)
rec1 := rl.Rectangle{0, 0, f32(target1.texture.width), -f32(target1.texture.height)}
rl.DrawTextureRec(target1.texture, rec1, {0, 0}, rl.WHITE)
rl.EndShaderMode()
rl.EndTextureMode()
```

## results

<img src="demo.png" width="400">