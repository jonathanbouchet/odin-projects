package main

import "core:path/filepath"
import "core:fmt"
import "core:strings"
import rl "vendor:raylib"

Animation_Frames :: struct {
    name: ANIMATION_NAME,
    textures: [dynamic]rl.Texture,
}

Player_Animations :: struct {
    animations: [8]Animation_Frames,
}

load_directory_textures :: proc(pattern: string) -> map[string]rl.Texture {
    textures := make(map[string]rl.Texture)
    matches, err := filepath.glob(pattern)
    if err != nil {
        fmt.printfln("Error: %v", err)
        return textures
    }

    for match in matches {
        // path, _ := strings.replace_all(match, "\\", "/")
        // fmt.printfln("match: %v, path: %v", match, path)
        fmt.printfln("match: %v", match)
        path := match
        // Splits the string by the forward slash
        elements := strings.split(path, "/")
        defer delete(elements)

        if len(elements) > 2 {
            third_dir := elements[2]
            fmt.println(third_dir) // extract the directory name where the textures are saved
            fmt.println(typeid_of(type_of(third_dir)))
            textures[third_dir] = rl.LoadTexture(fmt.ctprintf("%s", path))
        }
        // path := match
        // // fmt.println(typeid_of(type_of(path)))
        // textures[path] = rl.LoadTexture(fmt.ctprintf("%s", path))
    }

    for match in matches {
        delete(match)
    }
    delete(matches)

    for key, value in textures {
        fmt.println("Key:", key)
    }

    return textures
}

unload_directory_textures :: proc(textures: map[string]rl.Texture) {
    for path, texture in textures {
        // delete(path)
        rl.UnloadTexture(texture)
    }
    delete(textures)
}
