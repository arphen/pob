# Quick Start - Building Path of Building on macOS M4

## Step 1: Install Homebrew (if needed)

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Add to PATH (for Apple Silicon Macs)
echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
eval "$(/opt/homebrew/bin/brew shellenv)"
```

## Step 2: Run the Build Script

```bash
./build_macos.sh
```

This will:
- Install all required dependencies (LuaJIT, CMake, etc.)
- Clone and build SimpleGraphic
- Build all Lua native modules (lcurl, lua-utf8, LuaSocket, LuaFileSystem)
- Copy everything to the `runtime/` directory

**Note:** The build takes about 5-15 minutes depending on your Mac.

## Step 3: Run Path of Building

```bash
./run_macos.sh
```

That's it! Path of Building should now launch.

## What the Scripts Do

### build_macos.sh
- Checks for Homebrew and all dependencies
- Creates a temporary build directory (`../pob_build_temp`)
- Clones repositories for all native modules
- Compiles everything as native ARM64 binaries
- Copies the built `.dylib` files to `runtime/`

### run_macos.sh
- Sets up library paths (`DYLD_LIBRARY_PATH`)
- Launches Path of Building with LuaJIT

## Troubleshooting

### "Homebrew not found"
Install Homebrew first (see Step 1 above)

### "LuaJIT not found" 
```bash
brew install luajit
```

### Build errors
Try installing Xcode Command Line Tools:
```bash
xcode-select --install
```

### "cannot load module" errors
Re-run the build script:
```bash
./build_macos.sh
```

Check that all `.dylib` files are present:
```bash
ls -la runtime/*.dylib
```

### Graphics/display issues
Make sure GLFW is installed:
```bash
brew install glfw freetype
```

## Native ARM64 Build

Your M4 Mac runs native ARM64 code - **no Rosetta 2 or x86 compatibility mode needed!** All modules are compiled specifically for Apple Silicon.

To verify:
```bash
file runtime/*.dylib
```

You should see `arm64` in the output for all files.

## Development Mode

Running from the repository automatically enables "Dev Mode" which provides:
- `F5` - Restart the program
- `Ctrl + ~` - Toggle console (may not work on all keyboards)
- `Alt` - Show additional debug info in tooltips
- Automatic updates are **disabled**

## For More Details

See `BUILD_MACOS.md` for comprehensive build instructions and manual build steps.
