# Train yards

Pick a yard using the list at the top left. Arrow keys start and steer the train.
After a crash, Enter restarts the same yard. Picking another yard starts a fresh run.

| Character | Meaning |
| --- | --- |
| `#` | Wall |
| `.` | Floor |
| `S` | Engine start on floor, facing right |

Each row has the same number of characters. Use exactly one `S`, leave three floor
cells to its left for the carriages, and leave the cell to its right open.
Keep the floor connected so passengers can be reached.

- Open Yard has a wide loop around two small obstacles.
- Split Yard has a broken wall through the middle.
- Freight Yard has five blocks to steer around.

To add a yard, save another `.txt` map in this folder. The game finds these files
and sorts them by filename. The filename becomes the name in the yard list.
Run `deno task test` to check every map. `export_presets.cfg` includes `levels/*`
in the web build.
