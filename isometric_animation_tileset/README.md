- goal: read frames tileset data
- each png :
    - is a 8 rows (animation) x 10 frames
    - has a size of 1280x1024 pixels so a single animation-frame is 128x128 pixels
- in `assets`, for this model, there are 4 files:
    - `idle`
    - `idle_shadow`
    - `walk`
    - `walk_shadow`
- the animations are : `S`, `W`, `N`, `E`, `SE`, `SW`, `NW`, and `NE` 

- pipeline:
1. read `JSON` that defines the location of the `png's` in the repo
2. for each file:
    - loop over rows and cols and save the (`row_id`, `col_id`) of each animation-frame, by slicing 128x128 in an array (fixed ?)

- the (`row_id`, `col_id`) array will be used to draw all the frames of a single animation using `Raylib`:

```odin
rl.DrawTexturePro(texture, source, dest, rl.Vector2{dest.width/2, dest.height}, 0 , rl.RAYWHITE)
```

where: 
- `texture` is the png file
- `source`: the animation-frame corresponding to (`row_id`, `col_id`): type is `rl.Rectangle`
- `dest`: the location on the screen where to draw the animation-frame: type is `rl.Rectangle`
- `0`: no rotation
- `rl.RAYWHITE`: no color

### format

```json
{
    "idle": 
    { 
        "S": 
        {
            "data": [[0, 0, 128, 128], [128, 0, 128, 128], ..., [1152,0, 128, 128],],
        }, // 1st row
        "SW": 
        {
            "data": [[0, 128, 128, 128], [128, 128, 128, 128], ..., [1152, 128, 128, 128],],
        }, //2nd row
        ..., // 8th row
        "src" : "assets/scorpion_idle.png"
    }
}
```