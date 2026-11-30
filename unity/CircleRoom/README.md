# The circle room, in Unity

The circle room (`web/bedroom/playable.html`: the round room at the top of Wren Tower, with the bubble den) as a Unity project. Unity 2022.3 LTS, built-in render pipeline.

**Status (2026-11-29):** the model was checked in Blender and the scripts compile against Unity 2022.3.6f1. The scene itself has not been built or played in Unity yet, so lighting, shaders and walking are untested.

## Open it

1. In Unity Hub choose **Add**, then pick this folder (`unity/CircleRoom`). Open it with Unity 2022.3.
2. The first time, Unity downloads the glTFast package (it reads the `.glb` model), then builds the scene by itself. This takes a few minutes.
3. Open `Assets/CircleRoom/Scenes/CircleRoom.unity` if it is not open already, and press **Play**.

If the scene is missing, or after a new export, use the menu **Wrenhaven > Build Circle Room Scene**.

## Controls

| | |
|---|---|
| Walk | W A S D, Shift to hurry |
| Look | Mouse (click the Game view to hold the mouse, Esc to let go) |
| Use | E, when a line of text shows at the bottom: the desk, the tea table, the lanterns |

## What is in it

- **The whole room** as it stands in the web version on a rainy evening: stove lit, candles lit, tea table up, lanterns down, desk down. About 2,600 meshes with their textures.
- **Elenwë and Juniper**, models frozen in the pose they hold when the room opens (Elenwë at the desk, Juniper by the stove). They do not move or talk yet.
- **Lights**: every lamp, candle, the stove and the cool light from the window, placed and coloured from the web room. Warm ones flicker.
- **Folding furniture**: the desk, tea table and lanterns move when you use them. The roof, shutters and ladder are set up too, with no prompt yet: select them under `Folding furniture` and tick **Is Out** while playing.
- **Walking** uses the same floor plan as the web room, including the three steps down into the bubble den.
- **Windows** show an overcast sky and sea with rain; the stove window shows fire.
- **Sound**: rain on the roof, rain on the big window, the stove, a clock.
- **Hidden things** from the web room (stand-ins, bed linen for when you are in bed) are in the model, switched off.

## What is not in it yet

Talking to the companions, their animation, the hearts, getting into bed, the matches, the day turning, the weather settings, the 3D headland outside, the way to the Lantern Bath, and the web room's lens (depth of field, glow). The picture will not match the web room exactly: Unity's lamps fall off differently, so the builder approximates. `LampScale` and `AmbientScale` at the top of `Assets/CircleRoom/Editor/CircleRoomBuilder.cs` set the overall brightness.

## Making the model again

The model is exported from the running web page, so a change to the web room can be brought across.

```
python scripts/unity/export_server.py
```

Then open `http://127.0.0.1:8765/web/bedroom/playable.html?solo&shot&export` in a browser and wait until the tab's title says `export: done`. This writes `Assets/CircleRoom/Model/CircleRoom.glb` and `CircleRoom.json`. Back in Unity, run **Wrenhaven > Build Circle Room Scene**.

## Files

| | |
|---|---|
| `Assets/CircleRoom/Model/` | The exported model and its data (lights, glows, moving parts, floor plan) |
| `Assets/CircleRoom/Editor/CircleRoomBuilder.cs` | Builds the scene from the model and the data |
| `Assets/CircleRoom/Scripts/` | Walking, folding furniture, flicker, the film curve |
| `Assets/CircleRoom/Shaders/` | Rain window, stove fire, glows, film curve |
| `Assets/CircleRoom/Audio/` | Four recordings copied from `assets/audio/` (see `assets/CREDITS.md`) |
