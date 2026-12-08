# Design

## Target

Steer a little train around a 24×24 rail yard and pick up waiting passengers.
Each passenger adds a carriage, so turns get tighter as the train gets longer.

## Menu choices

Two items from two different groups (see the D4 guide's "The menu" tab).

| Item | Group | Done when (in your words) |
| --- | --- | --- |
| Text-file levels | Language | We can play three yards drawn as text maps. A legend explains the tiles, and we can add a yard without editing the game code. Tests load each map and check that the train has a clear start. |
| Scripted sound effects | Content | Starting a run, picking up a passenger, and crashing each play a distinct sound. A script makes all three sounds, and game signals trigger them. |

The yard list at the top left switches between Open Yard, Split Yard, and Freight
Yard. Each is a text file in `levels/`. Pick one, then press an arrow key to start.
Enter retries the same yard after a crash. A new `.txt` file appears in the list
without changing the game code. The character legend is in `levels/README.md`.

`Level` checks row widths, tile characters, one start marker, the four train cells,
and the first step. The tests load every map and also check that its floor is
connected. `export_presets.cfg` includes the maps in the web build.

For the sound item, `tools/build_sfx.py` makes `start.wav`, `passenger.wav`, and
`crash.wav`, plus the powerup sounds and music. `Session` emits `train_started`,
`passenger_collected`, and `train_crashed`. The sound players in `app/main.gd`
listen to those signals. The start whistle plays once when a run begins.

## Words we use

Each word your project uses, what it means, and where it lives in code. A few are
already here from the starter; keep them accurate as you change things.

| Word | Meaning | In code |
| --- | --- | --- |
| cell | one square of the grid | `Vector2i` |
| session | one run, from waiting for the first arrow key to crashing | `Session` in `core/session.gd` |
| tick | a step of the rules in which the moving train advances one cell if the way is clear | `Session.tick()`, `Dragon.tick()` |
| tile kind | what a cell is made of, such as `floor` or `wall` | `Board.TILES`, `TILES` in `tools/build_art.py` |
| piece | one model in the kit: head, straight, turn, tail | `Kit.Piece`, `PIECES` in `tools/build_art.py` |
| passenger | a pickup that adds one carriage and one point | `Session.passenger_cell`, `Session.score` |
| yard | a text map with walls, floor, and a train start | `Level` in `core/level.gd`, `levels/*.txt` |

## Playtesting

### Playtesting feedback

> The passenger counter is a little confusing. With double points active, collecting
> one passenger makes it increase by two. Showing the score and actual passenger
> count separately would make it easier to understand.

Change: The HUD now shows Score and Passengers separately. Score uses
`Session.score`, while Passengers uses `Session.delivered`, so double points do not
inflate the displayed passenger count.

The earlier score display update passed 23 tests. With text levels and the start
signal added, the test suite has 31 tests.

## Where things live

`core/session.gd` handles pickups, score, powerups, and crashes. `core/dragon.gd`
handles movement and queued turns. `core/board.gd` tells the rules which cells are
solid. `core/level.gd` reads the text maps and finds the train start.

`app/main.gd` passes keys to the session, updates the score label, plays sounds,
and draws the train. `app/stage.gd` draws the floor and walls. For example, when
the train reaches a passenger, the session grows the train and emits
`passenger_collected`. The app plays the pickup sound and reads the new score.

## Adding a tile kind

Add the tile name and its `solid` value to `Board.TILES` in `core/board.gd`.
Add a model builder with the same name to `TILES` in `tools/build_art.py`.
Then add a character for it to `Level.LEGEND` in `core/level.gd` and describe the
character in `levels/README.md`. Put the character into a map, run `deno task art`,
and run `deno task ci`. The stage groups cells by tile name and draws the matching
mesh, so it can draw the new tile using the same path.

## Patterns, and what they bought us

The turn queue in `Dragon` uses Command. It saves quick arrow presses and applies
one turn per tick, so two presses between ticks are handled in order.

`Board.TILES` uses Type Object. Floor and wall are rows of data with a `solid`
value, so the collision rule asks what the tile does. The train segments share
meshes, and the stage uses a MultiMesh for each tile kind. This is Flyweight and
keeps us from making a separate mesh for each cell.

Powerups use Strategy. Ghost, double points, and slow have the same interface.
`PowerupRegistry` registers the classes, and `Session` calls their methods. This
helps with open/closed because another powerup can be added as a class and a
registry entry. Keeping those rules in `core/` also gives the app one job, showing
and playing what the session reports.

## One idea we carried over

The problem is that a movement rule gets hard to test when it also reads keys,
updates the screen, and plays sounds.

We kept the rules apart from the engine, like the core in the earlier TypeScript
work. A test can make a session, give it a direction, and check the next cell.

Here the core uses GDScript classes that extend `RefCounted`. The app uses Godot
nodes and connects to the core's signals. Signals make it easy to connect a
pickup to a sound. The tests run with headless Godot instead of Deno. That means
we need the Godot tool installed even when we only want to test the rules.

## Sources we relied on

Claims about how Godot or Blender behaves, checked against the documentation for the
versions we run (Godot 4.7, Blender 5.2). Add a row when a decision depends on one.

| Claim | Source (link) | How we checked it |
| --- | --- | --- |
| The unconnected Principled BSDF Base Color is exported as the glTF material's base color. | [Blender 5.2 manual, glTF Base Color](https://docs.blender.org/manual/en/5.2/addons/scene_gltf2.html#base-color) | Rebuilt the kit with `deno task art` and checked that Godot imports the red Train Paint (`#b82f35`) on the locomotive. |
| DirAccess can list files inside a project directory. | [Godot 4.7, DirAccess](https://docs.godotengine.org/en/4.7/classes/class_diraccess.html) | The map tests discover and load the three yard files. |
| Non-resource files need an export include filter. | [Godot 4.7, exporting projects](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_projects.html#resource-options) | `levels/*` is included in `export_presets.cfg`. |
