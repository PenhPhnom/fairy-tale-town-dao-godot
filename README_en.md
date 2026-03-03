# Fairy Tale Town DAO

A simplified anime-style 3D voxel sandbox game developed with Godot 4 + GDScript. The core gameplay is inspired by Minecraft, focusing on a lightweight, cartoonish open-world building and exploration experience.

---

## Project Introduction

- **Core Gameplay**: 3D voxel world exploration, block building/destruction, chunk auto-generation, dynamic material switching based on exposed block faces (e.g., surface soil + random rounded edges)
- **Art Style**: Simplified anime style (low-poly + cartoon shader + soft rounded blocks)
- **Tech Stack**: Godot 4 (Forward+ renderer), pure GDScript development, MultiMesh batch rendering (voxel performance optimization)
- **Target Platforms**: Windows / macOS / Linux (expandable to Android / iOS in the future)

---

## Software Architecture

### Project Structure

```
Fairy-Town-DAO/
├── .git/                 # Git version control directory
├── .godot/               # Godot engine cache directory
├── .gitattributes        # Git attributes configuration
├── .gitignore            # Git ignore file configuration
├── scripts/              # Core logic scripts
│   ├── block/
│   │   └── BlockType.gd  # Block type definitions, material mapping, neighbor detection
│   └── world/
│       ├── Chunk.gd      # Chunk generation, mesh merging, lazy loading management
│       └── NoiseGenerator.gd # Terrain noise generation (natural terrain)
├── GameMain.gd           # Main game entry (initializes global state)
├── GameManager.gd       # Global manager (chunk loading/unloading, world state sync)
├── PlayerController.gd  # Player control (movement, camera, block interaction)
├── cube_cylinder.tscn   # Test scene (optional, for debugging)
├── icon.svg              # Project icon
├── main.tscn            # Main scene (world root, camera, lighting)
├── project.godot        # Godot project configuration
├── LICENSE              # Open-source license
└── README.md            # Project documentation (Chinese & English)
```

### Core Design Principles

1. **Chunk Lazy Loading**: Only load chunks around the player to reduce startup/runtime performance overhead
2. **Data-Rendering Separation**: Block data stored in memory arrays (O(1) direct access), rendering handled via MultiMesh batch processing
3. **Hot-Reload Friendly**: Based on Godot's native PCK resource pack, supports script/material hot-reloading

---

## Installation Guide

### Prerequisites

1. Download and install Godot 4.2+ stable (Forward+ renderer): https://godotengine.org/download/
2. Clone this repository to your local machine:

```bash
git clone https://github.com/your-username/fairy-tale-town-dao.git
```

### Running the Project

1. Open Godot editor, click "Import Project", select the `project.godot` file in the repository root
2. Wait for resource indexing to complete (first import ~10 seconds, instant thereafter)
3. Click the "Run" button (▶️) at the top of the editor to start the game

### Notes

- It is recommended to place the project on an SSD for faster resource loading
- If startup is laggy, you can disable "Auto Refresh Resources" (Editor Settings → FileSystem → uncheck)

---

## Usage Guide

### Basic Controls

| Key | Action |
|-----|--------|
| WASD | Player movement |
| Mouse | Camera control |
| Left Click | Break block |
| Right Click | Place block |
| Scroll Wheel | Switch held block type |
| Tab | Toggle inventory UI |

### Core Gameplay

- **World Exploration**: Chunks automatically load around the player as they move; distant chunks unload automatically
- **Block Interaction**: After breaking/placing blocks, surrounding blocks automatically detect exposed faces and switch between "soil (surface/rounded)" / "stone (underground)" materials
- **Building**: Supports basic block stacking; "Crafting System" and "Building Templates" coming soon

---

## Contributing

### Contribution Workflow

1. Fork this repository to your GitHub/Gitee account
2. Create a new feature branch: `git checkout -b Feat_block_crafting_system`
3. Commit your changes: `git commit -m "feat: add block crafting logic"`
4. Push the branch: `git push origin Feat_block_crafting_system`
5. Create a Pull Request, describe the feature/fix, and wait for review and merge

### Contribution Guidelines

- **Code Style**: Follow GDScript official conventions (variables in lowercase with underscores, function names starting with verbs)
- **New Features**: Prioritize performance (avoid per-node operations, prefer batch APIs)
- **Commit Messages**: feat (feature) / fix (bug fix) / docs (documentation) / style (formatting)

---

## Development Roadmap

- [x] Basic voxel chunk generation + neighbor detection
- [x] Simplified anime-style shader (rounded blocks)
- [ ] Block crafting system
- [ ] Creature / NPC basic logic
- [ ] Mobile platform support (Android / iOS)

---

## Acknowledgments

- Thanks to the Godot engine for providing lightweight 3D development capabilities
- Voxel logic design inspired by Minecraft, adapted with a simplified anime-style visual redesign
