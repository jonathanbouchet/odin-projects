## ITCH.io gamejam
- `Dungeon Crawler Limited Jam 2026`
- theme: `this image of a stone egg in ruins in Stuttgart.`
- Limited Resolution and Color: 100K pixels and at most 64 colors (total)

## 2026-12-12, 1st Day: Brainstorming
- key words: `egg`, `stone`, `ruins`, `dungeon crawler`
    - `dungeon crawler` -> `maze`
    - `maze` -> `Theseus and Minotaur`
    - `stone` -> `Medusa` , killed by `Perseus`
- my idea: you are `ThEGGeus`, tasked to kill the Minotaur. Hovever, the beast get echoes of it and asked his beloved friend, `Medusa`, to help him.
Engage in Minoataur's maze lair, avoud the `medusas` that will transform you into stone if detected, and killed the half-man, half-bull

- color palette chosen: 'GAMEBOY'

<img src="gb_palette.png" width="200">

### in place
- grid system: 
    - _The game must be grid-based, where movement happens on a square grid. The player (with his character(s)) as well as any visible enemies (either single or a group) need to occupy a full cell on this grid. Movement for player and enemies must be one cell at a time (no "half steps"). Animations for the movement are allowed. Movement is only allowed to the adjacent cells. No Diagonals._
    - The game must feature 90° turns in four cardinal directions (one button press resulting in a 90° turn). Smooth transitions between 90° angles are allowed. Mouse-look is permitted as a temporary way to look around.
    - Games with movement up or down, turning 90° up and down, gravity changes and similar are allowed. In these cases rules for the horizontal grid also apply vertically.
- UI
- aseprite tiles `32x32`:
    - wall
    - floor
    - ceiling
    - door
    - medusa
    - minotaur
- enemy patrol (wip) 

#### Assets
<img src="assets/textures/wall.png" width="64">

<img src="assets/textures/door.png" width="64">

<img src="assets/textures/ceiling.png" width="64">

<img src="assets/textures/floor.png" width="64">

<img src="assets/textures/medusa.png" width="64">

#### Current Status
<img src="v0.png" width="400">


### ideas to do
- mechanic: while patrolling, the medusas can spot you. If yes, they will rush to you and shoot a ray that can transform you into stone
    -  you need an `item`: a mirror, to reflect the ray
- [ ] items: mirror to fight the medusa
- [ ] CRT filter
- [x] Greek font
- [ ] Game menu

## 2026-12-13, Day #2
### brainstorming

- mechanic: to bypass having multi-levels, why not hiding the boss (= minotaur) in the medusa NPC, ie the player has to _kill_ to the medusa to reveal the boss
    - in that case, everything lives in a big giant level 

### to do
- [x] change the screen resolution to fit 100k pixels:
    - `400x240` is a possible candidate because it leaves places for the UI while giving a _rectangular_ game screen
- [x] fix `wall` asset because we see the boundaries of the tiles
- [x] `floor` asset: add some coloring to show the boundary between it and a `wall`

### Status

<img src="v1.png" width="200">

- switch to `400x240` (it looks so tiny ...), added waypoints, player, enemy, path icons on the minimap, fixed some textures

## 2026-12-15, Day #4
### Status
- [x] added enemy patrol and chase state when detected:
    - how it works for now: the enemy moves on a determined path (waypoints). When the player enters its `detection_area`, the enemy moves towards him
    - I have added a disk area to show the detection area, as well as color coding (maybe for debugging)
- [x] added the texture that represents the player (= an egg) and when the enemy collides with the player, it shows the partial `stone` egg
- that will be the health system: instead of `HP` values, the player `egg` will have a values, 1/3 stoned, 2/3 stones, full stone = death [wip]
    - `TO DO`: what is the mechanism to transition from htese values ? time based
        - if you leave the `detection_area`, you stop loosing life
- [x] brainstorm the game mechanic: to defeat the medusa, you need to find a `mirror` item that will alllow the player to reveal its identity
    - when the minotaur is revealed, it enters the combat phase 
    - there will be another game item: `sword` that will just boost your atk value. Example: Minotaur has MP=100.
        - hitting the head  -> 25 HP (with sword: 50 HP)
        - hitting the torse -> 10 HP (with sword: 20 HP)
    - after the minotaur is hit, we reset the medusa and the player has to re-reveal the minotaur again

<img src="v2.png" width="200">

## 2026-12-20, Final day
- game has been submitted to the JAM and posted on [itch](https://jonathanbouchet.itch.io/theggeus)

<img src="theggeus_tittle_screen.png" width="200">
<img src="theggeus_instruction_screen.png" width="200">
<img src="theggeus_exploration.png" width="200">
<img src="theggeus_boss_fight.png" width="200">

### Final Features

- title, hints, won, last, game play and boss fight screens
- only 1 enemy patrolling
- 2 items to pickup
- boss fight: it consists of a 3second window where the player has to click a part of the boss:
    - head -> 15 pts, torso -> 10, legs -> 5 pts ; double if equipped with the sword
    - there's a texture to represent the boss's health, that's updated according his health
- at the lost screen, there's another screen to show hints if needed
- added background music and item pickup

### Comments - Post-mortem

- need to schedule a full-day in a JAM for building the WASM. Once again, several issues happened:
    - refactoring multiple files into a single one
    - just do variables declaration outside the `init :: proc` then the assignment in the `init :: proc`
    - remember: always remove the main `for !rl.WindowShouldClose() {`
    - remove the defer delete: issue was in the original `main`, they will be deleted at the end of the script. In the single file, they only live for the time of the `init :: proc`. Meaning when `update :: proc` is run, all objects are deleted
    - on itch: remember to match the screen resolution with the one defined in the build
- improvements not done:
    - randomize item locations, enemy path, player location
    - add more sound clues
    - boss fight: the boss should also has a turn. right now it's only a 3sec window for you to hit either the head, torso, or legs
    - pixel art for title screen 
- what went well: a `Game` state is actually really useful to test different part of the game. Mine was:

```odin
Game_State :: enum {
    INIT,
    INTRO,
    HINT,
    RUN,
    BOSS,
    WON,
    END,
}
...
game:= Game{
		maps = map_data,
		debug = false,
		tile_debug = false,
		view = rl.LoadRenderTexture(i32(WIDTH), i32(HEIGHT)), // game window
		player = p,
		shader = rl.LoadShader("assets/shaders/basic.vs", "assets/shaders/basic.fs"),
		ui = ui_main,
		state = .INIT, // <- easy to change on the fly to skip the other part of the game
		boss_duration = 3.0,
		background_music = rl.LoadMusicStream("assets/sounds/background.wav"),
		steps_music = rl.LoadMusicStream("assets/sounds/footstep_stone_01.ogg"),
		pickup_music = rl.LoadMusicStream("assets/sounds/pickup.ogg"),
	}
```


## DO NOT DELETE

I'm applying a `texture2D` on a mesh like this:

```odin
texture_original := rl.LoadTexture('wall_64x64.png')
defer rl.UnloadTexture(texture_original)
model := rl.LoadModelFromMesh(rl.GenMeshCube(1.0, 1.0, 1.0)) // full cube
model.materials[0].maps[rl.MaterialMapIndex.ALBEDO].texture = texture_original
```

- `wall_64x64.png` is a png made with `Aseprite`. 
- The model is a simple cube on which I applied the texture.
- I then display the mesh with the following:

```odin
position_cube := rl.Vector3{ -10.0, 1.5, 0.0 } // Set model position
rl.DrawModel(model, position_cube, 1.0, rl.RAYWHITE)
```

- However I noticed that the texture is flipped around Z, meaning the details on the bottom of the png now appear on top of the cube.
- reason:
>  That’s usually a texture-coordinate orientation mismatch: image files are commonly treated as top-left-origin, while the generated mesh’s UVs may map the vertical axis the other way. Flip the image vertically before uploading it, or invert the mesh UV v values.

### Solution 1
- by modyfing the original image

```odin
image := rl.LoadImage('wall_64x64.png')
defer rl.UnloadImage(image)

rl.ImageFlipVertical(&image)
texture_original := rl.LoadTextureFromImage(image)
defer rl.UnloadTexture(texture_original)
```

### Solution 2
- by using `shaders`

```cpp
void main()
{
    vec2 uv = vec2(fragTexCoord.x, 1.0 - fragTexCoord.y);
    vec4 baseColor = texture(texture0, uv) * fragColor;

    vec3 normal = normalize(fragNormal);
    // ...rest of your lighting code
}
```

- I choose `solution 2` because I plan to add some lighting. However it had some side effects on the `ceiling`
- this sprite has a black background with color the same of the game window background. This was a trick to add transparency for the walls.
- but as a result, it meant now that the ceiling was also reflecting the light from the source, breaking the _mood_ of the level
- a quick fix was to redo the sprite w/o background color