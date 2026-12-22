## Sprite Stacking

- Sprite stacking is a 2D game-rendering technique that fakes 3D volume by drawing horizontal "slices" of an object stacked on top of each other with a small vertical offset (often 1 pixel per layer).
- Rotate every slice by the same angle around a shared center, and the pile reads like a chunky, rotatable 3D model without needing a full 3D pipeline.