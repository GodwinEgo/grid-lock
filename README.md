# Grid Lock

A Sokoban-style grid puzzle game built with Godot 4.

## Play Online
🎮 [Play on itch.io](#) ← add your itch.io link here

## Features
- 5 hand-crafted, solvable puzzle levels
- Full undo system (unlimited undos)
- Move counter per level
- Visual feedback — boxes turn green when placed on target
- Level progression with N key
- Clean grid-based rendering (no external assets)

## Controls
| Key | Action |
|-----|--------|
| Arrow Keys / WASD | Move player |
| Z | Undo last move |
| R | Restart current level |
| N | Next level (when level complete) |
| M / Escape | Main Menu |

## How to Play
Push all brown boxes onto the green cross targets. You can only push boxes — not pull them. Use Z to undo mistakes.

## Built With
- **Engine:** Godot 4.7
- **Language:** GDScript
- **Rendering:** GL Compatibility (Web-ready)

## Project Structure
```
grid-lock/
├── scenes/
│   ├── main_menu.tscn
│   └── game.tscn
├── scripts/
│   ├── main_menu.gd
│   └── game.gd        # Full Sokoban engine: grid, undo stack, HUD, 5 levels
├── icon.svg
└── project.godot
```

## Running Locally
1. Download [Godot 4](https://godotengine.org)
2. Open Godot → Import → select `project.godot`
3. Press F5 to play
