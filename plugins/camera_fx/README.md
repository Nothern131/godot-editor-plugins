# Camera FX

2D camera effects: shake, zoom, flash, hit-stop

## Features

- Screen shake with intensity control
- Zoom in/out with smooth transition
- Color flash overlay
- Hit-stop (freeze) effect
- Mount script to any Camera2D with one click

## Installation

1. Copy this folder into your project's `addons/` directory
2. Open Project → Project Settings → Plugins in Godot Editor
3. Enable the plugin

## Usage

Click "Mount Script" to attach camera effects to your Camera2D, then call `camera.shake()`, `camera.zoom_to()`, `camera.flash()`, `camera.screen_freeze()` from code.

## Requirements

- Godot 4.4+
- No external dependencies

## License

MIT License
