## Flappy Bird
- Flappy bird was a mobile game from 2013. It was a sleeper hit, gaining sudden and massive popularity in 2014, likely due to attention from a popular YouTuber at that time. The game was removed from the App store after it’s sudden popularity due to negative media attention.
- The game is extremely simple, and was designed to mimic the feeling of bouncing a ping pong ball on a paddle for as long as possible.

## Goals
- Create a game world with a floor.
- Add an object that represents the main character. Apply a constant force to the character so it falls to the floor.
- Add obstacles on the right of the game area. The obstacles should slide across the screen toward the left. The obstacles will appear in pairs, with a vertical gap between them.
    - The game obstacles (pipes) will move off of the screen and never be used again. You might want to delete them once they are no longer useful. Or, better yet, re-use them by moving them to the right side of the screen once they move off of the left side!
- Detect when the character collides with the floor or obstacles, and reset the game when a collision occurs.
- Accumulate one point for each obstacle that the player passes. Display the score.
- Stretch goals:
    - Add some sounds that will play each time the player gains a point, and when the player loses.
    - Add a basic game-over screen to display the player’s score.
    - Track the high-score between play sessions and display the high score alongside the current score.
    - Add some background art! Try layering the background and scrolling at a different rate to the foreground obstacles. This is called Parallax scrolling.

## DevLog
### 2026-12-29
- [x] game resolution: `288x512`, or mobile-like
- [x] player:
    - subject to gravity
    - can only move vertically
- [x] obstacle:
    - [x] created by pairs
    - [x] horizontal movement right -> left 
    - [x] same speed ?
    - note : all obstacles are equidistant along x-axis -> so it translates as spawning a new block at constant time.

So far after day 1:

<img src="v0.png" width="400">

- player can only jump
- obstacles have fixed size, are created every second, and move right to left
    - the way its done is that there's an array containing `obstacle` struct. A `spawn_obstacles` is run at every frame and evaluates if the array frame_timer is greater than a constant (1s) in order to spawn new obstacles. It is reset then if that's the case.

```odin
Obstacle :: struct {
    position: rl.Vector2,
    velocity: rl.Vector2,
    speed: f32,
    top_length: f32,
    bottom_length: f32,
    width: f32,
    top_color: rl.Color,
    bottom_color: rl.Color,
}

Obstacles :: struct {
    obstacles: [dynamic]Obstacle,
    frame_timer: f32,
    frame_length: f32,
}

spawn_obstacles :: proc(obs: ^Obstacles) {
    dt := rl.GetFrameTime()
    obs.frame_timer += dt
    if obs.frame_timer > obs.frame_length {
        obs.frame_timer = 0
        // create Obstacle and append to obstacles array
}
```

- next steps:
    - [x] collision detection
    - [ ] variable size for the obstacle: As I'll be using Aseprite for the textures, I'm thinking of having 4 sets of top / bottom obstacles, each one having a different length , so I can combine them and keep the art work minimal

### 2026-12-30
- added collision detection
- added textures for the bird and fly animation
- added score calculation

After day 2:

<img src="v1.png" width="400">

### 2026-12-31
- most of the work was related to adapt the collision detection and rendering from using primitive shapes to actual textures

After day 3:

| game rendering | with bounding boxes |
| :---: | :---: |
| ![Before](v2.png) | ![After](v3.png) |