# Git LFS adoption plan (proposal, not adopted)

Prepared 19 December 2026 for Henry's decision. Nothing here is switched on: there is no `.gitattributes` and no file has moved to LFS.

## Why now

| Where | Size of the files it holds |
| --- | --- |
| main today | 6.6 MB (atlas images, the prototype) |
| PR #5 / #6 | 46.6 MB |
| Largest files | `market_art.glb` 25.3 MB, Golden Hours textures 1 to 3.3 MB each, `grove.glb` 3.1 MB, Golden Hours renders 1.6 and 2.6 MB, `fish_stall.glb` 0.8 MB |

Plain Git keeps every version of every binary forever, and every clone downloads all of them. One more revision of `market_art.glb` adds another 25 MB to every clone. With LFS, Git stores a small pointer and the file itself is downloaded only for the version checked out.

The moment that matters is merging PR #5: its 40 MB enters main's history for good unless it moves to LFS first.

## What GitHub gives for free

A GitHub Free personal account includes 10 GiB of LFS storage and 10 GiB of LFS bandwidth a month ([GitHub docs](https://docs.github.com/en/billing/concepts/product-billing/git-lfs)). GitHub Actions downloads count against the owner's bandwidth. With no payment method, going over disables LFS for the rest of the month; with one, it is billed. So:

- The CI workflow already caches LFS files and only downloads them when one changes (`.github/workflows/godot-ci.yml`).
- Each full clone (Henry's laptop, Petra's environment) costs the size of the current binaries, about 40 MB today.
- 10 GiB of storage holds roughly 400 revisions of `market_art.glb`.

## Which files

Proposed `.gitattributes`, for when it's adopted:

```
# 3D sources and exports
*.glb   filter=lfs diff=lfs merge=lfs -text
*.gltf  filter=lfs diff=lfs merge=lfs -text
*.blend filter=lfs diff=lfs merge=lfs -text
*.fbx   filter=lfs diff=lfs merge=lfs -text
# Painting sources (Krita)
*.kra   filter=lfs diff=lfs merge=lfs -text
*.psd   filter=lfs diff=lfs merge=lfs -text
# Textures and renders under the art and game asset folders only
art/**/*.png        filter=lfs diff=lfs merge=lfs -text
art/**/*.jpg        filter=lfs diff=lfs merge=lfs -text
game/assets/**/*.png filter=lfs diff=lfs merge=lfs -text
game/assets/**/*.jpg filter=lfs diff=lfs merge=lfs -text
*.exr   filter=lfs diff=lfs merge=lfs -text
*.hdr   filter=lfs diff=lfs merge=lfs -text
# Audio
*.wav   filter=lfs diff=lfs merge=lfs -text
*.ogg   filter=lfs diff=lfs merge=lfs -text
```

Stays plain Git: everything Godot writes as text (`.tscn`, `.tres`, `.import`, `.uid`, `.gd`, shaders, `project.godot`), Blender Python scripts, JSON, docs, and the atlas in the repository root (its fonts and images are small, and it must keep opening straight from a download).

## Options

**A. LFS from the next import, no history rewrite (recommended).** Add `.gitattributes` on a small PR into main before PR #5 merges. PR #5's 40 MB stays as ordinary Git, once. Every binary added or changed afterwards (Petra's v0.10, characters, North Road kit updates) goes to LFS. Nothing anyone has pushed changes. Cost: main's history keeps 40 MB of plain binaries.

**B. Move PR #5 and #6's binaries into LFS before they merge.** `git lfs migrate import` on those two branches rewrites their history and needs a force push to both draft PRs. Main stays lean for good. Cost: the draft branches' commits all change (Petra's commits too, though the files stay byte-identical), and anyone with a copy of those branches has to fetch them again.

**C. Wait.** Fine until the next large art import. After PR #5 merges, the only way to move its files is a history rewrite of main, which I wouldn't recommend.

## Steps when Henry says yes (option A)

1. Henry and Petra: install Git LFS once (`git lfs install`; Git for Windows already includes it). Petra's Codex environment needs `git-lfs` too.
2. Claude: a small PR with `.gitattributes` and a CI check that fails if a file matching it arrives as a plain blob (`git lfs fsck --pointers`).
3. After it merges, new and changed binaries go to LFS automatically on commit. Clones need nothing special beyond step 1.
4. Check usage monthly in GitHub Settings → Billing for the first few months.

To undo: `git lfs migrate export` turns LFS files back into plain Git files.

Not needed for a team of three: LFS file locking. Petra and Claude don't edit the same `.blend` at the same time.
