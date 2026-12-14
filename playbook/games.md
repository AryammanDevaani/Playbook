<!-- Topic file of the Engineering Playbook. DO NOT EDIT THIS COPY INSIDE A PROJECT: the master is _playbook/playbook/games.md. -->

# Playbook topic: Games

Read this file before any work on a game: starting one, building, testing, exporting or releasing it. It is one part of the Engineering Playbook: the core, `ENGINEERING_PLAYBOOK.md`, is loaded in every session and its index lists every topic file. Section numbers are the same in every file, so a rule that cites “4.18” is found through that index.

The core holds for games as for every project: the prime directives, the way of working (0.1), code quality (4.20), working files (4.22), the hand-off (4.27), the definition of done (5) and the documents (7). This file adds what is different for games. Most of it was learned building the owner’s first game and kept in a separate games playbook until 2026-12-03 (version 0.11.0), when the owner asked for one playbook for everything; the general rules at the top of 4.55 are reference, from the sources at the end.

---

### 4.55 Games

**General rules (reference)**
1. **Use an engine unless the game is tiny:** Godot (free, open source) by default; Unity or Unreal when a reason is written down (their licence terms change, so read the current ones); a web game in plain canvas, or a library like Phaser, for small browser games.
2. **The game loop runs game logic at a fixed time step and draws as often as the screen allows,** so the game plays the same on a slow phone and a fast computer; movement is scaled by elapsed time, never by frames.
3. **Saves are never lost:** written in full to a new file and then renamed (4.48), with a version number in the save so an update can read old saves.
4. **Playable by more people:** remappable controls, subtitles, colour-blind-safe signals (never colour alone), adjustable text size, a way to reduce flashing and screen shake (4.34).
5. Anything with money (in-game purchases, ads) follows the store rules (4.50), and anything for children follows the laws and store rules for children’s data.
6. **Multiplayer:** the server decides what is true; never trust what a player’s copy of the game reports.
7. **Make original games:** our own names, art, music and rules. Never copy an existing game’s characters, art, levels or look.

**A games repository: one repository, one folder per game**
1. The owner’s games share one repository, one folder per game (`<repo>/<game>/`). The playbook copy sits at the repository’s root (synced like any project’s, section 8), and each game’s `CLAUDE.md` imports it with `@../ENGINEERING_PLAYBOOK.md` and names this file. There is no separate games playbook.
2. **One session works on one game.** It reads and writes that game’s folder only, never another game’s; a feature worth sharing reaches other games through this file. It stages and commits only its own game’s folder, never `git add` at the repository root.
3. **Other places a game may write,** each named in the game’s own `CLAUDE.md` with the owner’s yes and its date: the test site folder in the games repository (test builds only, its host settings and `robots.txt`), and the `games/` folder of the owner’s website repository for live builds, never anything else in that repository. Everything else (other games, other repositories, the keys repository) is off-limits.

**Stack**

| Layer | Choice | Why |
|---|---|---|
| Engine | Godot 4, the version named in the game’s `CLAUDE.md`, run from its command line | Free, open source, exports to the web and to app stores |
| Language | GDScript, statically typed | C# cannot export to the web in Godot 4 |
| Renderer | Compatibility (OpenGL / WebGL 2) | Required for the web export, and the lightest on phones |
| Target | The web first (phone and computer browsers), apps later; so touch-first, light, and nothing that works only in a browser or only in an app | Most players are on phones |
| Web export | Single-threaded | Works on any static host without special headers, and on iPhone Safari |
| Map data (games of real places) | OpenStreetMap, plus other free, legal sources (below) | Its licence allows reuse |
| Add-ons and packages | None by default; each asked for first, its licence recorded | Directive on installs; legal |

**Seeing it: the testing loop** (the game form of 4.31). The agent runs and looks at every change itself, without asking first: tests prove logic, only a run and a screenshot prove the game.
1. **A headless run after every change,** reading every error and warning: `"$GODOT" --headless --path . --quit-after <frames>`. A warning is a fault unless the owner agrees it can stay. Scan the output for `SCRIPT ERROR` too: the test tools count only their own checks.
2. **A normal (windowed) run for anything the player sees,** with screenshots saved to the game’s ignored `debug/` folder, every one looked at before reporting. Headless runs draw nothing.
3. **A debug autoload in every game** that saves screenshots, dumps the scene tree and key variables to a text file, and replays a scripted list of inputs (taps, drags, keys, waits, checks) so a test plays the same way every time and exits with a pass or fail code. It is active only in debug runs on a computer, never in exported builds.
4. **Two sizes every time:** a phone (about 390 × 844, or 844 × 390 for a landscape game) and a computer (about 1280 × 720). Read the text on the screenshot, not only the picture. Spacing is measured edge to edge as the eye sees it.
5. **Seeing the Godot editor:** when the owner points at something in the editor, the agent looks at it with the desktop app’s computer use (asked for once); when that is off, it says so and works from the files, which hold everything the editor shows. The owner can watch a run the agent starts in the app’s Terminal panel, or press Play (F5) in the editor.
6. **When the owner has the editor open,** it asks about files changed outside Godot: the answer is always **Reload from disk**, or the editor overwrites the agent’s changes on its next save. The agent says so whenever it changes `project.godot` or a scene.

**Performance budget** (measured at every web export, written in the game’s testing document). Built for the slowest player: a cheap phone on mobile data gets the same game.

| Measure | Target |
|---|---|
| Download before the first screen (compressed) | As small as possible; never grows without a reason |
| Time until playable on a mid-range phone, 4G | 10 s or better |
| Frame rate during play | 60 fps on a mid-range phone; never below 30 |
| Any single file in the repository | Under 20 MB; anything bigger is flagged (Git LFS only with the owner’s yes) |

1. **The phone does little work:** nothing repeated every frame that could run once or on change; no allocation in hot loops; many similar things drawn in one call (a MultiMesh or one custom draw), never one node each. 450 dots drawn one by one ran at about 33 fps on a fast Mac; one `MultiMeshInstance2D` ran at about 145.
2. **Small files:** images compressed and no larger than shown; audio as Ogg Vorbis at modest quality; fonts subset to the characters used; data files compact.
3. **Nothing waits on something slow:** heavy content loads in the background behind the game’s own loading screen.
4. **Measured before and after** any speed change, on the built game.

**Code** (beyond 4.20)
1. **One home for every fact:** one palette file for colours, one motion tokens file, one place for tuning numbers (speeds, limits, scores), the Input Map for input names, one place for text the player reads.
2. **Static typing everywhere** (`var speed: float = 80.0`, `func lane_count() -> int:`), with the untyped-variable warnings on.
3. **A rule that needs no scene** (a score formula, a traffic rule) lives in its own script, so it is tested alone.
4. **A stage is one enum value,** never several true/false flags, with its allowed moves in one table beside it.
5. **Signals upward, calls downward;** no `get_node("../../..")` chains.
6. **Never name a method, enum or variable after something of Godot’s** (`Control`, `Light`, `Node`, `is_connected`, `name`): the script fails to load or hides a built-in. Pick specific names (`JunctionControl`, `has_road_access`).

**Conventions** (beside 4.12)
1. **File and folder names lowercase with dashes only**: `traffic-signal.gd`, `road-map.tscn`, `level-data/`. Exceptions: names a tool reads by exact spelling (`README.md`, `CLAUDE.md`, `CREDITS.md`, `project.godot`, `icon.svg`) and generated folders. Inside code, GDScript’s habits: `snake_case` variables and functions, `PascalCase` classes and nodes, `CONSTANT_CASE` constants.
2. Solid colours, no gradients, no emoji in the interface; one accent colour on a neutral base (a second only with the owner’s yes). Colours that carry meaning (red for a jam) are allowed, never as the only signal.
3. Fonts cover every character the game shows; check the character map before adopting one.

**Touch, motion, loading and pause**
1. **Touch first,** then mouse and keyboard; nothing depends on hover or right-click. Targets at least 48 × 48 px with room between them; text at least 16 px on a phone; controls inside the phone’s safe area (`DisplayServer.get_display_safe_area()`).
2. **Orientation:** each game says which it supports. A landscape-only game sets sensor landscape for app builds and shows a full-screen “turn your phone sideways” cover whenever the screen is taller than wide (a phone browser cannot be forced to turn); that cover’s text is about twice the normal size, because a portrait phone shrinks a landscape screen to about half.
3. **Choose the base screen size for phones early:** with `canvas_items` stretch it decides how big everything looks (Godot’s default 1152 × 648 shrinks a 32 px label to about 11 px on a portrait phone). A landscape base around 800 × 400 keeps 16 px text readable.
4. **Map gestures:** pinch to zoom and drag to pan; mouse wheel and drag on a computer. The browser never fights the game: no page scroll, no double-tap zoom, no text selection while playing.
5. **Motion:** one tokens file; feedback 100 to 200 ms, interface moves 200 to 500 ms; a reduced-motion setting (on when the browser asks) that cuts shake, flashes and decorative movement; nothing flashes more than three times a second.
6. **Loading:** every wait shows the game’s own loading screen with progress where it can be measured, and the export’s HTML shell is in the game’s colours. The engine’s logo and icon are replaced by the game’s own before a live release.
7. **Pause:** a pause button on every play screen, always in the same corner; losing focus (tab hidden, phone locked) pauses the game; the browser’s back button never loses progress silently.

**Legal, privacy and real places**
1. **Every third-party asset** (art, sound, music, fonts, data, add-ons) is used only if its licence allows it, and is recorded in the game’s `CREDITS.md`: name, author, source link, licence, what changed.
2. **A credits screen in every game,** built from the engine’s own data (`Engine.get_license_text()`, `Engine.get_copyright_info()`, `Engine.get_license_info()`), so Godot’s MIT licence and every part bundled with it always match the engine version; plus every third-party asset and every attribution a data licence asks (for OpenStreetMap: “© OpenStreetMap contributors”, linked to openstreetmap.org/copyright).
3. **No official logos or trademarks** (transport operators, railways, brands, governments), and no sensitive sites (defence or restricted installations) marked on a map.
4. **Privacy and fairness:** no personal data (no accounts, analytics, ads or tracking unless the owner decides otherwise, and then 4.29 applies); saved progress stays on the player’s device; **no real-money stakes or prizes of any kind.**
5. **Real places:** maps from OpenStreetMap; other data from any free, legal source, each in `CREDITS.md` with its licence, never from a service whose terms forbid reuse. Data merged into OpenStreetMap data falls under its share-alike licence (ODbL). Download only the area a level needs, once, with the owner’s yes; convert it into a compact data file inside the game (it never fetches map data while playing); keep the converter in the game’s `tools/` and the large raw download out of Git; record the date and query in the decisions document and `CREDITS.md`. Estimated values (for example floor counts from heights) are marked as estimates in the data.

**Git** (beside the core’s Git rules)
1. Every game’s `.gitignore` ignores at least `.godot/`, `export/`, `build/`, `debug/`, `temp/`, `.env*`, `export_credentials.cfg`, signing keys and `.DS_Store`. Never commit the `.godot/` cache or an exported build to the games repository.
2. **Commit Godot’s `.uid` files** (one beside each script): Godot uses them to keep links working when a file moves.
3. An empty `.gdignore` in `debug/`, `temp/` and `export/` stops Godot importing screenshots, stray files and exported icons as game assets.
4. Before every commit: the headless run passes, nothing secret is staged, nothing under `.godot/`, `export/`, `build/` or `debug/` is staged.

**Web export and release**
1. **Two export presets:** “test site” (adds `<meta name="robots" content="noindex, nofollow">` through `html/head_include`) and “live”. Compatibility renderer, threads off; data, tests, tools and docs left out. Mobile texture compression also needs the project’s ETC2/ASTC import setting, or the export refuses; leave it off when the game has no textures.
2. **Test site first, then live**: every build goes to the games test site first, in a folder named after the game’s folder, and that site follows 4.14 item 4 (found by nobody). Only on the owner’s word does the same build go live under the real name the owner chooses, at `<website>/games/<name>/`, without the noindex tag.
3. **Live builds go only in the website repository’s `games/<name>/` folder.** That website publishes `main` directly, so **every push there is a live release: the owner’s yes every time, and nothing else is pushed.** Its sitemap and any page that links to the game are changed only in the website’s own session.
4. Test every export in a real browser at phone and computer sizes before handing it over, and measure the download size and time until playable (the budget above).

**The tests every game keeps** (beside 4.45)

| Kind | What it proves, for example |
|---|---|
| Starts clean | The headless run shows no error, no warning and no `SCRIPT ERROR` |
| Pure rules | Score formulas, traffic rules, state moves: each with a small script run headless |
| Replayed play | A scripted list of inputs plays a level the same way every time, and the result is checked |
| Screens | Screenshots at phone and computer size for every screen that changed |
| Data | The converted data loads, and every road connects to the network it should |
| The real tap path | Taps land where a method says (a junction’s place on screen, converted from game space to window pixels), not only the logic behind them |

**Documents.** A game keeps the core’s document set (section 7) in its own folder, named in lowercase like every game file: `CLAUDE.md` (the game, its folders, its own rules, how to run it), `CREDITS.md`, and in `docs/`: `README.md`, `product.md`, `project-profile.md`, `status.md`, `plan.md`, `architecture.md`, `data-model.md`, `runbook.md`, `security.md`, `testing.md`, `decisions.md`, `tech-debt.md`. Each is the core’s document of the same name (`status.md` is `STATUS.md`, `tech-debt.md` is `TECH_DEBT.md`, and so on). Every game gets all of them on day one, each holding what is true so far and marking the rest “not yet”. The core’s steps that read a document (section 0) read the game’s lowercase file.

**Starting a new game** (beside section 6)
1. **Owner:** the game’s name, idea and who it is for; **agent** writes them into the game’s `CLAUDE.md` and `docs/product.md`.
2. **Agent:** the game’s folder as a Godot 4 project with the Compatibility renderer; check the Godot command line works.
3. **Agent:** `.gitignore` (above); `CLAUDE.md` importing the playbook copy at the repository root, with the game’s own context and rules; every document above, including `CREDITS.md`.
4. **Agent:** the debug autoload, copied from an earlier game and adapted.
5. **Agent:** show `git status`; commit on the owner’s yes.

**Learned while building**
1. **Window size for tests:** a project’s desktop window setting beats Godot’s `--resolution` option, so the debug tools set the window size themselves (for example `--debug-size=390x844`).
2. **On a Mac a hidden window is not drawn:** a test window behind another stalls or takes stale screenshots. Keep the test window on top, and let a screenshot wait two process frames instead of `RenderingServer.frame_post_draw`, which can stall a run for good.
3. **3D in the Compatibility renderer: keep light energies low:** sun and ambient around 0.3, tone mapping linear (the usual values wash every colour to white). Check true colours by drawing one surface in a pure test colour.
4. **A pleasing low-poly city, cheaply** (the “scale model” look): merge everything static into a few meshes (ground layers, buildings, trees in one MultiMesh); stack flat layers apart so they never flicker (a few centimetres close up, tens of centimetres for big areas seen from far away); darken wall colours towards the ground; set the level on a thick tile with darker sides; warm sun with soft orthogonal shadows whose reach follows the camera’s distance; light haze; one accent colour for what matters.
5. **3D tests measure the camera, not pixels:** check the camera’s distance before and after a zoom step, with thresholds set per test for the level’s size and the screen’s shape.
6. **Until the player moves the camera, a screen resize re-fits the level;** otherwise the opening view depends on when the window settled.
7. **Hide overhead structures while editing** (viaducts, flyovers above junctions), as city builders do, so what lies under them can be seen and tapped.
8. **Editable maps only ever add points, never remove them,** so indices held elsewhere (signals, routes) stay valid; rebuild meshes and the network at most once per frame, however many changes arrived.
9. **After a Godot update,** install the web export templates for the new version and rerun every test before exporting.
10. **Big real maps are heavy on phones:** a whole district can mean over a million building vertices. Measure the frame rate on a phone before building on it, and plan a simpler far-away view.

**Sources:** Godot documents (docs.godotengine.org), including web export, Compatibility renderer, `.uid` files and command line; Game Accessibility Guidelines (gameaccessibilityguidelines.com); “Fix Your Timestep” (gafferongames.com); OpenStreetMap copyright and ODbL (openstreetmap.org/copyright).

Last checked: 2026-12-03.
