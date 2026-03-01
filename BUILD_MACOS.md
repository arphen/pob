# Building Path of Building on macOS (Apple Silicon M4)

This guide will help you build Path of Building Community on your M4 MacBook Pro.

## Overview

Path of Building requires several native modules to be compiled for ARM64 (Apple Silicon):
- **SimpleGraphic** - Custom graphics library
- **lcurl** - Lua bindings for libcurl
- **lua-utf8** - UTF-8 support for Lua
- **LuaSocket** - Networking for Lua
- **LuaFileSystem** - File system operations

Since the pre-built binaries are for Windows (x64), we need to compile everything from source.

## Prerequisites

### 1. Install Homebrew (if not already installed)

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

After installation, add to your PATH (for M-series Macs):
```bash
echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
eval "$(/opt/homebrew/bin/brew shellenv)"
```

### 2. Install Build Dependencies

```bash
brew install luajit cmake pkg-config curl glfw freetype
```

## Building

Use the automated build script:

```bash
chmod +x build_macos.sh
./build_macos.sh
```

Or follow the manual steps below.

## Manual Build Steps

### 1. Clone and Build SimpleGraphic

```bash
cd ..
git clone https://github.com/PathOfBuildingCommunity/PathOfBuilding-SimpleGraphic.git
cd PathOfBuilding-SimpleGraphic
mkdir build && cd build
cmake .. -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_ARCHITECTURES=arm64
make -j$(sysctl -n hw.ncpu)
cp libSimpleGraphic.dylib ../../pob/runtime/
cd ../..
```

### 2. Build lcurl (Lua CURL)

```bash
git clone https://github.com/Lua-cURL/Lua-cURLv3.git
cd Lua-cURLv3
mkdir build && cd build
cmake .. -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_ARCHITECTURES=arm64
make
cp lcurl.so ../../pob/runtime/lcurl.dylib
cd ../..
```

### 3. Build lua-utf8

```bash
git clone https://github.com/starwing/luautf8.git
cd luautf8
gcc -O2 -fPIC -I$(brew --prefix)/include/luajit-2.1 -c lutf8lib.c -o lutf8lib.o
gcc -bundle -undefined dynamic_lookup lutf8lib.o -o lua-utf8.dylib
cp lua-utf8.dylib ../pob/runtime/
cd ..
```

### 4. Build LuaSocket

```bash
git clone https://github.com/lunarmodules/luasocket.git
cd luasocket
make PLAT=macosx LUAINC=$(brew --prefix)/include/luajit-2.1
cp src/socket.so.3.1.0 ../pob/runtime/socket.dylib
cd ..
```

### 5. Build LuaFileSystem (lfs)

```bash
git clone https://github.com/lunarmodules/luafilesystem.git
cd luafilesystem
gcc -O2 -fPIC -I$(brew --prefix)/include/luajit-2.1 -c src/lfs.c -o lfs.o
gcc -bundle -undefined dynamic_lookup lfs.o -o lfs.dylib
cp lfs.dylib ../pob/runtime/
cd ..
```

## Running Path of Building

After building all modules, run:

```bash
cd pob
./run_macos.sh
```

Or manually:

```bash
cd pob
DYLD_LIBRARY_PATH=./runtime luajit src/Launch.lua
```

## Troubleshooting

### "cannot load module" errors
- Make sure all .dylib files are in the `runtime/` directory
- Check that they're compiled for arm64: `file runtime/*.dylib`

### Graphics issues
- Ensure GLFW and FreeType are properly installed
- SimpleGraphic may need additional dependencies

### Missing symbols
- Rebuild with matching LuaJIT version from Homebrew
- Check compiler flags match between modules

## Notes

- **No Rosetta needed**: Native ARM64 build
- **Dev mode**: Running from source automatically enables developer mode
- **Updates disabled**: In dev mode, auto-updates are disabled

## Resources

- [SimpleGraphic Repository](https://github.com/PathOfBuildingCommunity/PathOfBuilding-SimpleGraphic)
- [Contributing Guide](CONTRIBUTING.md)
