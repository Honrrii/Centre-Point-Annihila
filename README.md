# Centre-Point Annihila

An illustrated, GM-facing campaign atlas for a cosmos-sized world. Start with **Campaign → The Thirteenth Bell**, a three-scene adventure for an introductory party. Read the choices behind the blue door before the session. The Ribweaver encounter assumes four level 2 characters. The rest of the bestiary provides fiction and encounter prompts for the GM to adapt.

## Open the atlas

Open `index.html` in a modern browser. Keep the assets folder beside it. Alternatively, serve the repository on a consistent local origin with `python3 -m http.server 3000 --bind 127.0.0.1`. There is no package install, database or API key.

Use **Land Index** to find all 32 lands and six hidden isles. The layers button reveals hidden markers. Drag to pan or rotate, use the wheel or pinch to zoom, and press **0** to reset the view. **/** searches across every collection. Search and the land index include GM secrets even when their pins are hidden.

The 2D and 3D views use the same painted chart. Scale reflects sailing time through tuned ports. The 3D view wraps the art around a shaded sphere and leaves a narrow open ocean between chart edges. It models no local terrain elevations.

## Keep a journal

Each entry has a bookmark and session notes. The five calamities in Campaign have independent trackers. Start at 0, advance to the corresponding omen, and move back if the party intervenes. These settings use browser local storage and can be lost when moving a file, changing origins, clearing browser data or ending private browsing. Use **Campaign → Export notes & threat progress** regularly. This produces a human-readable Markdown record for safekeeping. There is no automatic sync or import.

## Edit and share

- Edit the pipe-separated records in `lore.js`. Treat them as trusted source code. Avoid raw HTML, backticks, dollar-brace expressions or extra pipes inside a field.
- Keep existing rows in order. Bookmarks and notes use the category and row number, and home regions use zero-based land indices. The first eight lands have prominent markers. The coordinate grid runs from (0,0) at top left to (1200,800) at bottom right.
- `assets/chart.js` embeds a WebP to let the globe sample pixels without external requests. The five creature sheets each have four columns and three rows in bestiary order. Illustrations were generated for this atlas.
- `atlas.js` handles projection, map layers and navigation. `app.js` handles the collection views, details and journal.
- Run `node bundle.mjs` with Node 20+ to check the catalog and create a standalone `Annihila.html` with all assets embedded. Adjust the expected counts and portrait sheets if expanding the catalog. The bundle contains the setting, including GM secrets. Personal notes stay in the browser.
- Cinzel and DM Sans are under the SIL Open Font License. Lucide icons and font license texts are included in `assets/`.
