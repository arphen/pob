#!/bin/bash

# Run script for Path of Building on macOS
# Sets up library paths and launches the application

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUNTIME_DIR="$SCRIPT_DIR/runtime"

# Check if LuaJIT is installed
if ! command -v luajit &> /dev/null; then
    echo "Error: LuaJIT not found."
    echo "Please install it via Homebrew:"
    echo "  brew install luajit"
    exit 1
fi

# Check if required libraries exist
MISSING_LIBS=0
for lib in libSimpleGraphic.dylib lcurl.dylib lua-utf8.dylib socket.dylib; do
    if [ ! -f "$RUNTIME_DIR/$lib" ]; then
        echo "Warning: $lib not found in $RUNTIME_DIR"
        MISSING_LIBS=1
    fi
done

if [ $MISSING_LIBS -eq 1 ]; then
    echo ""
    echo "Some libraries are missing. Please run the build script first:"
    echo "  ./build_macos.sh"
    echo ""
    read -p "Continue anyway? (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Set library path for dylibs
export DYLD_LIBRARY_PATH="$RUNTIME_DIR:${DYLD_LIBRARY_PATH}"

# Set Lua package paths to include runtime directory
export LUA_PATH="$SCRIPT_DIR/src/?.lua;$SCRIPT_DIR/runtime/lua/?.lua;;"
export LUA_CPATH="$RUNTIME_DIR/?.dylib;$RUNTIME_DIR/?.so;;"

echo "Starting Path of Building..."
echo "Runtime directory: $RUNTIME_DIR"
echo "Source directory: $SCRIPT_DIR/src"
echo ""

# Change to script directory and launch
cd "$SCRIPT_DIR"
luajit src/Launch.lua "$@"
