# PROJECT G1

A tactical team shooter for Fortnite (UEFN + Verse). Think Valorant rounds with Overwatch-style hero abilities: pick a class, one life per round, and win rounds by capturing the zone. Up to 5v5.

Built by Will, with Claude helping on Verse code and design.

## What's in here

| Folder | What goes in it |
| --- | --- |
| `docs/` | Design docs. Start with [docs/design-v1.md](docs/design-v1.md). |
| `verse/` | Copies of the game's `.verse` files from the UEFN project. |
| `digests/` | Epic's generated Verse API digests, used to check that code only calls APIs that really exist. |

## How the Verse files get into UEFN

UEFN keeps your Verse code inside the project folder on your PC, not in this repo:

```
C:\Users\wwbri\OneDrive\Documents\Fortnite Projects\PROJECT_G1\Plugins\PROJECT_G1\Content\
```

(The easiest way to find the exact folder: in UEFN open **Verse > Verse Explorer**, right-click a `.verse` file, and choose to show it in Explorer.)

For now the workflow is simple:

1. New or changed `.verse` files are written in `verse/` in this repo.
2. Copy them into the project's `Content` folder above.
3. In UEFN, click **Verse > Build Verse Code**, then fix any errors.
4. When you change a file in UEFN yourself, copy it back into `verse/` and commit it.

## Updating the digests

The digests change with each Fortnite update. After an update, copy the new `*.digest.verse` files from the same folder where you found `Verse.digest.verse` into `digests/` and commit them. We want all three:

- `Verse.digest.verse` (core language) - added
- `Fortnite.digest.verse` (devices, characters, teams, UI) - **still needed**
- `UnrealEngine.digest.verse` (math, transforms, colors) - **still needed**
