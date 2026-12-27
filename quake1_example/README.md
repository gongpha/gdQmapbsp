# Qmapbsp Quake1 Example

This folder contains a simple Quake1 BSP viewer, PAK/WAD explorers, a basic Quake movement character, and some entity implementations like `trigger_*` and `func_*`

This viewer loads Quake maps from PAK files and can also open a loose `.bsp` from disk. It uses the selected mod's PAK files for textures, palette, and other game resources.

![image](https://user-images.githubusercontent.com/13400398/216873785-c92ece5b-fbfc-440e-9aaf-6c1e87fe0651.png)

Tested on some ID Software's Quake (Shareware) maps. Not all entities are implemented yet. And remember that you have to run this viewer on the full project. Because it contains bound keys for the player character.

## Usage
Run `hub.tscn`, enter your mod directory (containing `pak0.pak`), and click `Load`. On case-sensitive systems, uncheck `Convert PAK filenames to UPPERCASE` if your PAK files have lowercase names.

- For PAK maps : double-click a BSP in the file tree. If a matching MAP source is available in the optional `MAP Directory`, it is loaded too. Without a MAP source, the BSP is loaded on its own.
- For Loose BSP : click `Load BSP File...` after loading your PAK files, then select any `.bsp` from the filesystem. This uses BSP-only import, so BSPX BRUSHLIST collision is available without a source `.map`.
- For color lightmaps : a matching `.lit` beside the selected BSP is loaded automatically, if present. For loose BSPs, this is the filesystem location, not `user://packcache`. Embedded BSPX RGBLIGHTING has priority.

Collision note : for BSP-only maps, solid brush collision requires BSPX BRUSHLIST. Classic BSP files without BRUSHLIST may render without solid world collision unless you also supply a matching MAP source or provide another collision implementation.

The viewer is a sample, not a complete Quake engine. Some custom mod entities are not implemented.
