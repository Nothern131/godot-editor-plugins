# Auto Collision & Occlusion

Auto-generate collision shapes and light occluders from TileMap/Sprite2D

## Features

- Generate CollisionPolygon2D from TileMapLayer
- Generate LightOccluder2D from TileMapLayer
- Generate collision from Sprite2D texture alpha
- Douglas-Peucker polygon simplification
- One-click remove generated nodes

## Installation

1. Copy this folder into your project's `addons/` directory
2. Open Project → Project Settings → Plugins in Godot Editor
3. Enable the plugin

## Usage

Select a TileMapLayer or Sprite2D node, then click the corresponding button in the dock panel.

## Requirements

- Godot 4.4+
- No external dependencies

## License

MIT License
