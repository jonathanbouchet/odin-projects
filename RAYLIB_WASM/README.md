## Intro
- just a collection of notes for building WASM to deploy RAYLIB games in a browser
- it follows Karl Zylinski's recipes: https://github.com/karl-zylinski/odin-raylib-web/tree/main
    - all credits to him for the scripts

## Requirements
### Emscripten
- what is it : `Emscripten` is an open-source compiler toolchain that translates C, C++, and other LLVM-based languages into WebAssembly (Wasm) and JavaScript, allowing native applications to run directly inside web browsers, Node.js, and other Wasm runtimes at near-native speeds
- installation instructions are easy to follow: https://emscripten.org/docs/getting_started/downloads.html

```bash
# Get the emsdk repo
git clone https://github.com/emscripten-core/emsdk.git

# Enter that directory
cd emsdk

# Fetch the latest version of the emsdk (not needed the first time you clone)
git pull

# Download and install the latest SDK tools.
./emsdk install latest

# Make the "latest" SDK "active" for the current user. (writes .emscripten file)
./emsdk activate latest

# Activate PATH and other environment variables in the current terminal
source ./emsdk_env.sh
```

## Project Structure

```bash
source
├── main.odin. <-- your game
├── main_web
│   ├── emscripten_allocator.odin
│   ├── index_template.html
│   └── main_web.odin
├── utils.odin
├── utils_default.odin
└── utils_web.odin
```

## Notes
- my game initially was split into different `odin` files under the same package --> needed to have only 1 big file
- 