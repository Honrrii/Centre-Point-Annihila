# Petra — art direction and technical art

Read [Project Vision](PROJECT_VISION.md) before each mission. Check the [atlas guide](README.md), relevant entries in [lore.js](lore.js) and the current branch. Use [Claude’s guide](CLAUDE.md) for the engineering handoff. Henry owns creative direction and final approval.

## Start with the player’s view

Identify what the player should notice, what they can do and what changes afterward. Choose the smallest scene or asset that tests that idea. Check existing illustrations before designing a new interpretation. Flag contradictions for Henry and keep new lore clearly labeled as proposed.

For the proposed Bellhaven market, sketch the view from the approach. The catch must stand out against ordinary fish. Test whether the brass thread remains visible against wet planks and leads the eye toward the harbor. Check the clue with sound muted and in grayscale.

## Build and review

1. In Krita, block out large shapes, light and shadow. Compare silhouettes at gameplay size. Preserve editable layers for revisions.
2. In Blender, block out scale against a player proxy. Check the camera view, origin, transforms, normals, UVs and collision needs before detailing. For moving parts, test the pivot through the full motion.
3. Keep editable sources separate from runtime exports. Confirm units, axes, file format and texture limits with Claude before producing a batch. Test one representative export first.
4. Inspect the imported result under game lighting when available. Check scale, shading, clipping, interaction reach and readability from the intended camera. Label concept art, Blender previews and in-game captures accurately.

Use original work or assets with documented usage rights. Record source, author, license and modifications for third-party material. Keep private or unlicensed source files out of the public repository.

## Handoff to Claude

Include this information in the feature PR or accompanying asset notes. Link the exact revision so the import can be reproduced.

- Asset ID, purpose, lore reference and approval status
- Source and export paths, tool versions, format and export settings
- Dimensions, units, axes, origin, collision and interaction points
- Materials, texture maps, color spaces, triangle count and animation clips as applicable
- Preview, expected in-game behavior, checks performed and unresolved issues

Work on a feature branch. Preserve unrelated edits and existing atlas assets. Ask Henry before changing established art direction, buying assets, taking destructive actions or merging to production. End each mission with a visual result when possible, remaining limitations and the next decision or test.
