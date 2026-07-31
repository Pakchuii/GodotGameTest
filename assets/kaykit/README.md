# KayKit Character Replacement Assets

This folder contains generated GLB files used by the TPS project.

Source packages:
- KayKit Character Animations 1.1, CC0
- KayKit Adventurers Character Pack 2.0 FREE, CC0

Generated files:
- `animated_characters/Ranger_Animated.glb`
- `animated_characters/Rogue_Animated.glb`
- `animated_characters/Rogue_Hooded_Animated.glb`
- `animated_characters/Knight_Animated.glb`
- `animated_characters/Mage_Animated.glb`
- `animated_characters/Barbarian_Animated.glb`

The generated files keep the Adventurers character meshes and merge the Rig_Medium animation tracks from the Character Animations pack. The merge remaps animation target nodes by matching bone names.

To regenerate them after replacing the source packages, run:

```powershell
python tools\merge_kaykit_glb_animations.py
```
