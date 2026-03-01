#!/bin/bash
set -e

# Build script for Path of Building on macOS (Apple Silicon)
# This script compiles all required native modules for ARM64

echo "=========================================="
echo "Path of Building - macOS Build Script"
echo "=========================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$SCRIPT_DIR/../pob_build_temp"
RUNTIME_DIR="$SCRIPT_DIR/runtime"

# Check if Homebrew is installed
if ! command -v brew &> /dev/null; then
    echo -e "${RED}Error: Homebrew is not installed.${NC}"
    echo "Please install Homebrew first:"
    echo '/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
    echo ""
    echo "After installation, add to your PATH:"
    echo 'echo '"'"'eval "$(/opt/homebrew/bin/brew shellenv)"'"'"' >> ~/.zprofile'
    echo 'eval "$(/opt/homebrew/bin/brew shellenv)"'
    exit 1
fi

echo -e "${GREEN}✓ Homebrew found${NC}"

# Function to check and install dependencies
check_dependency() {
    if brew list "$1" &>/dev/null; then
        echo -e "${GREEN}✓ $1 already installed${NC}"
    else
        echo -e "${YELLOW}Installing $1...${NC}"
        brew install "$1"
    fi
}

# Install dependencies
echo ""
echo "Checking dependencies..."
check_dependency "luajit"
check_dependency "cmake"
check_dependency "pkg-config"
check_dependency "curl"
check_dependency "glfw"
check_dependency "freetype"
check_dependency "glm"

# Create build directory
echo ""
echo "Creating build directory..."
mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"

# Get LuaJIT include path
LUAJIT_INCLUDE="$(brew --prefix)/include/luajit-2.1"
if [ ! -d "$LUAJIT_INCLUDE" ]; then
    echo -e "${RED}Error: LuaJIT include directory not found at $LUAJIT_INCLUDE${NC}"
    exit 1
fi

echo -e "${GREEN}✓ LuaJIT include path: $LUAJIT_INCLUDE${NC}"

# Build SimpleGraphic
echo ""
echo "=========================================="
echo "Building SimpleGraphic..."
echo "=========================================="
if [ ! -d "PathOfBuilding-SimpleGraphic" ]; then
    git clone --recursive https://github.com/PathOfBuildingCommunity/PathOfBuilding-SimpleGraphic.git
fi
cd PathOfBuilding-SimpleGraphic
git pull

# Initialize submodules (includes glm and other dependencies)
echo "Initializing git submodules..."
git submodule update --init --recursive

# Install additional dependencies via Homebrew
echo "Installing SimpleGraphic dependencies..."
brew list glm &>/dev/null || brew install glm
brew list angle &>/dev/null || echo "Note: ANGLE not in Homebrew, using vcpkg or system libs"

rm -rf build
mkdir build && cd build

# Try building without vcpkg first (use system libraries)
echo "Configuring SimpleGraphic build..."
cmake .. -DCMAKE_BUILD_TYPE=Release \
         -DCMAKE_OSX_ARCHITECTURES=arm64 \
         -DCMAKE_INSTALL_PREFIX="$RUNTIME_DIR" \
         -DUSE_SYSTEM_LIBS=ON 2>/dev/null || \
cmake .. -DCMAKE_BUILD_TYPE=Release \
         -DCMAKE_OSX_ARCHITECTURES=arm64 \
         -DCMAKE_INSTALL_PREFIX="$RUNTIME_DIR"

echo "Building SimpleGraphic..."
make -j$(sysctl -n hw.ncpu)

# Copy the built library
if [ -f "libSimpleGraphic.dylib" ]; then
    cp libSimpleGraphic.dylib "$RUNTIME_DIR/"
elif [ -f "SimpleGraphic.dylib" ]; then
    cp SimpleGraphic.dylib "$RUNTIME_DIR/libSimpleGraphic.dylib"
else
    echo -e "${YELLOW}Warning: Could not find SimpleGraphic library, searching...${NC}"
    find . -name "*.dylib" -exec cp {} "$RUNTIME_DIR/libSimpleGraphic.dylib" \; -quit
fi

cd "$BUILD_DIR"
echo -e "${GREEN}✓ SimpleGraphic built${NC}"

# Build Lua-cURL
echo ""
echo "=========================================="
echo "Building lcurl (Lua CURL bindings)..."
echo "=========================================="
if [ ! -d "Lua-cURLv3" ]; then
    git clone https://github.com/Lua-cURL/Lua-cURLv3.git
fi
cd Lua-cURLv3
git pull
rm -rf build
mkdir build && cd build
cmake .. -DCMAKE_BUILD_TYPE=Release \
         -DCMAKE_OSX_ARCHITECTURES=arm64 \
         -DLUA_INCLUDE_DIR="$LUAJIT_INCLUDE"
make
# Find the built module
if [ -f "lcurl.so" ]; then
    cp lcurl.so "$RUNTIME_DIR/lcurl.dylib"
elif [ -f "src/lcurl.so" ]; then
    cp src/lcurl.so "$RUNTIME_DIR/lcurl.dylib"
else
    find . -name "*.so" -exec cp {} "$RUNTIME_DIR/lcurl.dylib" \;
fi
cd "$BUILD_DIR"
echo -e "${GREEN}✓ lcurl built${NC}"

# Build lua-utf8
echo ""
echo "=========================================="
echo "Building lua-utf8..."
echo "=========================================="
if [ ! -d "luautf8" ]; then
    git clone https://github.com/starwing/luautf8.git
fi
cd luautf8
git pull
gcc -O2 -fPIC -I"$LUAJIT_INCLUDE" -c lutf8lib.c -o lutf8lib.o
gcc -bundle -undefined dynamic_lookup lutf8lib.o -o lua-utf8.dylib
cp lua-utf8.dylib "$RUNTIME_DIR/"
cd "$BUILD_DIR"
echo -e "${GREEN}✓ lua-utf8 built${NC}"

# Build LuaSocket
echo ""
echo "=========================================="
echo "Building LuaSocket..."
echo "=========================================="
if [ ! -d "luasocket" ]; then
    git clone https://github.com/lunarmodules/luasocket.git
fi
cd luasocket
git pull
# Build with custom flags for macOS
make clean || true
make PLAT=macosx LUAINC="$LUAJIT_INCLUDE" LUALIB="$(brew --prefix)/lib"
# Find and copy the socket module
find . -name "socket.so*" -o -name "core.so" | while read file; do
    cp "$file" "$RUNTIME_DIR/socket.dylib"
    break
done
cd "$BUILD_DIR"
echo -e "${GREEN}✓ LuaSocket built${NC}"

# Build LuaFileSystem
echo ""
echo "=========================================="
echo "Building LuaFileSystem..."
echo "=========================================="
if [ ! -d "luafilesystem" ]; then
    git clone https://github.com/lunarmodules/luafilesystem.git
fi
cd luafilesystem
git pull
gcc -O2 -fPIC -I"$LUAJIT_INCLUDE" -c src/lfs.c -o lfs.o
gcc -bundle -undefined dynamic_lookup lfs.o -o lfs.dylib
cp lfs.dylib "$RUNTIME_DIR/"
cd "$BUILD_DIR"
echo -e "${GREEN}✓ LuaFileSystem built${NC}"

# Summary
echo ""
echo "=========================================="
echo "Build Complete!"
echo "=========================================="
echo ""
echo "Built modules in $RUNTIME_DIR:"
ls -lh "$RUNTIME_DIR"/*.dylib 2>/dev/null || echo "No .dylib files found"
echo ""
echo "Verify architecture (should show 'arm64'):"
file "$RUNTIME_DIR"/*.dylib 2>/dev/null | grep arm64 || echo -e "${YELLOW}Warning: Some modules may not be arm64${NC}"
echo ""
echo "To run Path of Building:"
echo "  cd $SCRIPT_DIR"
echo "  ./run_macos.sh"
echo ""
echo "Or manually:"
echo "  DYLD_LIBRARY_PATH=$RUNTIME_DIR luajit src/Launch.lua"
echo ""
