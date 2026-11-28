# Lighting presets

Time-of-day and weather lighting for every blueprinted room, plus the bedroom, library and tower landings.
Machine-readable data: `data/lighting-presets.json`. Visual grid: `docs/lighting-presets-preview.html`.

Status: proposal, tuned by eye. Verify each preset in engine before treating it as final.

## Presets

| Preset | Sun or moon | Sky (category) | Exposure EV | Bloom | Note |
|---|---|---|---|---|---|
| dawn | sun #ffc9a0, 0.6, elev 4, az 70 | overcast_pale_dawn | 0.0 | 0.25 | pale gray-blue dawn, the fire still breathing from the night |
| morning | sun #fff1dc, 1.8, elev 28, az 110 | partly_cloudy_soft | 0.2 | 0.2 | clean silver morning light with fog lifting off the trees |
| golden_hour | sun #ffb874, 2.4, elev 8, az 250 | clear_warm_sunset | 0.3 | 0.5 | low amber sun slanting in, gold dust and warm shadows |
| dusk | sun #ff9a62, 0.9, elev -2, az 260 | twilight_blue_orange | 0.1 | 0.45 | blue hour, with the lamps and candles taking over from the sky |
| night | moon #9fb6e0, 0.25, elev 35, az 200 | night_stars_clear | 0.0 | 0.4 | deep night, pools of warm light and the room's own glow |
| drizzle | sun #dfe6ea, 0.5, elev 30, az 180 | overcast_grey_soft | 0.1 | 0.2 | soft drizzle on the glass, everything hushed and silver |
| heavy_rain | sun #aab5bc, 0.15, elev 25, az 180 | overcast_dark_rain | 0.0 | 0.35 | heavy rain sheeting down the windows, the room drawing in close |
| storm | sun #8fa0b0, 0.05, elev 20, az 180 | storm_dark_clouds | -0.1 | 0.5 | a windstorm off the sea, with lightning flashing white through the glass |
| snow | sun #eef4fb, 0.9, elev 12, az 215 | overcast_bright_white | 0.3 | 0.35 | a rare light snow, the whole coast gone soft and white |

## Rooms

Each room lists its factors (how much window light, candle, lamp and outside air it gets) and its values for the night and golden hour presets. Every room has all nine presets in the JSON.

### Entrance Hall

*the first warm breath of the castle, with muddy boots by the door.*

Factors: window 0.6, candle 0.8, lamp 0.5, fog 0.8.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.36 | #8fa3b8 x0.266 | 0.0096 | 0.0 | 0.25 | 0.48 | 0.1 | 0.48 |
| morning | 1.08 | #c9d6df x0.342 | 0.0064 | 0.2 | 0.2 | 0.2 | 0.15 | 0.54 |
| golden_hour | 1.44 | #d9a77a x0.304 | 0.0112 | 0.3 | 0.5 | 0.56 | 0.3 | 0.6 |
| dusk | 0.54 | #6f7fa3 x0.228 | 0.016 | 0.1 | 0.45 | 0.72 | 0.4 | 0.48 |
| night | 0.0 | #2c3a5a x0.137 | 0.012 | 0.0 | 0.4 | 0.8 | 0.45 | 0.36 |
| drizzle | 0.3 | #9aa8b2 x0.38 | 0.028 | 0.1 | 0.2 | 0.64 | 0.35 | 0.42 |
| heavy_rain | 0.09 | #5f6d78 x0.266 | 0.048 | 0.0 | 0.35 | 0.8 | 0.45 | 0.3 |
| storm | 0.03 | #3f4c57 x0.19 | 0.064 | -0.1 | 0.5 | 0.8 | 0.5 | 0.24 |
| snow | 0.54 | #cdd9e6 x0.38 | 0.024 | 0.3 | 0.35 | 0.72 | 0.425 | 0.48 |

### The Library

*a cedar-vaulted atrium full of candle points and gilt spines.*

Factors: window 0.9, candle 1.0, lamp 0.8, fog 0.6.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.54 | #8fa3b8 x0.329 | 0.0072 | 0.0 | 0.25 | 0.6 | 0.16 | 0.72 |
| morning | 1.62 | #c9d6df x0.423 | 0.0048 | 0.2 | 0.2 | 0.25 | 0.24 | 0.81 |
| golden_hour | 2.16 | #d9a77a x0.376 | 0.0084 | 0.3 | 0.5 | 0.7 | 0.48 | 0.9 |
| dusk | 0.81 | #6f7fa3 x0.282 | 0.012 | 0.1 | 0.45 | 0.9 | 0.64 | 0.72 |
| night | 0.0 | #2c3a5a x0.169 | 0.009 | 0.0 | 0.4 | 1.0 | 0.72 | 0.54 |
| drizzle | 0.45 | #9aa8b2 x0.47 | 0.021 | 0.1 | 0.2 | 0.8 | 0.56 | 0.63 |
| heavy_rain | 0.135 | #5f6d78 x0.329 | 0.036 | 0.0 | 0.35 | 1.0 | 0.72 | 0.45 |
| storm | 0.045 | #3f4c57 x0.235 | 0.048 | -0.1 | 0.5 | 1.0 | 0.8 | 0.36 |
| snow | 0.81 | #cdd9e6 x0.47 | 0.018 | 0.3 | 0.35 | 0.9 | 0.68 | 0.72 |

Room extras: `ceiling_sky_panel_mirrors_sky`.

### Grand Dining Hall and candlelit alcove

*a long hall of floating candles and a round alcove painted with stars.*

Factors: window 0.5, candle 1.4, lamp 0.4, fog 0.5.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.3 | #8fa3b8 x0.245 | 0.006 | 0.0 | 0.25 | 0.84 | 0.08 | 0.4 |
| morning | 0.9 | #c9d6df x0.315 | 0.004 | 0.2 | 0.2 | 0.35 | 0.12 | 0.45 |
| golden_hour | 1.2 | #d9a77a x0.28 | 0.007 | 0.3 | 0.5 | 0.98 | 0.24 | 0.5 |
| dusk | 0.45 | #6f7fa3 x0.21 | 0.01 | 0.1 | 0.45 | 1.0 | 0.32 | 0.4 |
| night | 0.0 | #2c3a5a x0.126 | 0.0075 | 0.0 | 0.4 | 1.0 | 0.36 | 0.3 |
| drizzle | 0.25 | #9aa8b2 x0.35 | 0.0175 | 0.1 | 0.2 | 1.0 | 0.28 | 0.35 |
| heavy_rain | 0.075 | #5f6d78 x0.245 | 0.03 | 0.0 | 0.35 | 1.0 | 0.36 | 0.25 |
| storm | 0.025 | #3f4c57 x0.175 | 0.04 | -0.1 | 0.5 | 1.0 | 0.4 | 0.2 |
| snow | 0.45 | #cdd9e6 x0.35 | 0.015 | 0.3 | 0.35 | 1.0 | 0.34 | 0.4 |

### Kitchen and Pantry

*range heat, jam-jar candles and the smell of bread.*

Factors: window 0.4, candle 0.9, lamp 0.9, fog 0.6.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.24 | #8fa3b8 x0.224 | 0.0072 | 0.0 | 0.25 | 0.54 | 0.18 | 0.32 |
| morning | 0.72 | #c9d6df x0.288 | 0.0048 | 0.2 | 0.2 | 0.225 | 0.27 | 0.36 |
| golden_hour | 0.96 | #d9a77a x0.256 | 0.0084 | 0.3 | 0.5 | 0.63 | 0.54 | 0.4 |
| dusk | 0.36 | #6f7fa3 x0.192 | 0.012 | 0.1 | 0.45 | 0.81 | 0.72 | 0.32 |
| night | 0.0 | #2c3a5a x0.115 | 0.009 | 0.0 | 0.4 | 0.9 | 0.81 | 0.24 |
| drizzle | 0.2 | #9aa8b2 x0.32 | 0.021 | 0.1 | 0.2 | 0.72 | 0.63 | 0.28 |
| heavy_rain | 0.06 | #5f6d78 x0.224 | 0.036 | 0.0 | 0.35 | 0.9 | 0.81 | 0.2 |
| storm | 0.02 | #3f4c57 x0.16 | 0.048 | -0.1 | 0.5 | 0.9 | 0.9 | 0.16 |
| snow | 0.36 | #cdd9e6 x0.32 | 0.018 | 0.3 | 0.35 | 0.81 | 0.765 | 0.32 |

### Herbology and Alchemy Classroom

*green light through the plants and oil lamps on the benches.*

Factors: window 0.8, candle 0.6, lamp 0.7, fog 0.7.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.48 | #8fa3b8 x0.308 | 0.0084 | 0.0 | 0.25 | 0.36 | 0.14 | 0.64 |
| morning | 1.44 | #c9d6df x0.396 | 0.0056 | 0.2 | 0.2 | 0.15 | 0.21 | 0.72 |
| golden_hour | 1.92 | #d9a77a x0.352 | 0.0098 | 0.3 | 0.5 | 0.42 | 0.42 | 0.8 |
| dusk | 0.72 | #6f7fa3 x0.264 | 0.014 | 0.1 | 0.45 | 0.54 | 0.56 | 0.64 |
| night | 0.0 | #2c3a5a x0.158 | 0.0105 | 0.0 | 0.4 | 0.6 | 0.63 | 0.48 |
| drizzle | 0.4 | #9aa8b2 x0.44 | 0.0245 | 0.1 | 0.2 | 0.48 | 0.49 | 0.56 |
| heavy_rain | 0.12 | #5f6d78 x0.308 | 0.042 | 0.0 | 0.35 | 0.6 | 0.63 | 0.4 |
| storm | 0.04 | #3f4c57 x0.22 | 0.056 | -0.1 | 0.5 | 0.6 | 0.7 | 0.32 |
| snow | 0.72 | #cdd9e6 x0.44 | 0.021 | 0.3 | 0.35 | 0.54 | 0.595 | 0.64 |

### Wine Cellar

*low arches and fused candle stubs, with only a sliver of noon light.*

Factors: window 0.05, candle 1.2, lamp 0.3, fog 0.0.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.03 | #8fa3b8 x0.15 | 0.0 | 0.0 | 0.25 | 0.72 | 0.06 | 0.04 |
| morning | 0.09 | #c9d6df x0.194 | 0.0 | 0.2 | 0.2 | 0.3 | 0.09 | 0.045 |
| golden_hour | 0.12 | #d9a77a x0.172 | 0.0 | 0.3 | 0.5 | 0.84 | 0.18 | 0.05 |
| dusk | 0.045 | #6f7fa3 x0.129 | 0.0 | 0.1 | 0.45 | 1.0 | 0.24 | 0.04 |
| night | 0.0 | #2c3a5a x0.077 | 0.0 | 0.0 | 0.4 | 1.0 | 0.27 | 0.03 |
| drizzle | 0.025 | #9aa8b2 x0.215 | 0.0 | 0.1 | 0.2 | 0.96 | 0.21 | 0.035 |
| heavy_rain | 0.007 | #5f6d78 x0.15 | 0.0 | 0.0 | 0.35 | 1.0 | 0.27 | 0.025 |
| storm | 0.003 | #3f4c57 x0.108 | 0.0 | -0.1 | 0.5 | 1.0 | 0.3 | 0.02 |
| snow | 0.045 | #cdd9e6 x0.215 | 0.0 | 0.3 | 0.35 | 1.0 | 0.255 | 0.04 |

### Dungeon Archive

*candle and ghost-light in the stone, storms felt only as tremors.*

Factors: window 0.0, candle 1.1, lamp 0.2, fog 0.0.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.0 | #8fa3b8 x0.14 | 0.0 | 0.0 | 0.25 | 0.66 | 0.04 | 0.0 |
| morning | 0.0 | #c9d6df x0.18 | 0.0 | 0.2 | 0.2 | 0.275 | 0.06 | 0.0 |
| golden_hour | 0.0 | #d9a77a x0.16 | 0.0 | 0.3 | 0.5 | 0.77 | 0.12 | 0.0 |
| dusk | 0.0 | #6f7fa3 x0.12 | 0.0 | 0.1 | 0.45 | 0.99 | 0.16 | 0.0 |
| night | 0.0 | #2c3a5a x0.072 | 0.0 | 0.0 | 0.4 | 1.0 | 0.18 | 0.0 |
| drizzle | 0.0 | #9aa8b2 x0.2 | 0.0 | 0.1 | 0.2 | 0.88 | 0.14 | 0.0 |
| heavy_rain | 0.0 | #5f6d78 x0.14 | 0.0 | 0.0 | 0.35 | 1.0 | 0.18 | 0.0 |
| storm | 0.0 | #3f4c57 x0.1 | 0.0 | -0.1 | 0.5 | 1.0 | 0.2 | 0.0 |
| snow | 0.0 | #cdd9e6 x0.2 | 0.0 | 0.3 | 0.35 | 0.99 | 0.17 | 0.0 |

Room extras: `ghost_light`.

### The Study

*a book-lined room with a crackling fire and a green-shaded desk lamp.*

Factors: window 0.7, candle 1.0, lamp 1.0, fog 0.5.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.42 | #8fa3b8 x0.287 | 0.006 | 0.0 | 0.25 | 0.6 | 0.2 | 0.56 |
| morning | 1.26 | #c9d6df x0.369 | 0.004 | 0.2 | 0.2 | 0.25 | 0.3 | 0.63 |
| golden_hour | 1.68 | #d9a77a x0.328 | 0.007 | 0.3 | 0.5 | 0.7 | 0.6 | 0.7 |
| dusk | 0.63 | #6f7fa3 x0.246 | 0.01 | 0.1 | 0.45 | 0.9 | 0.8 | 0.56 |
| night | 0.0 | #2c3a5a x0.148 | 0.0075 | 0.0 | 0.4 | 1.0 | 0.9 | 0.42 |
| drizzle | 0.35 | #9aa8b2 x0.41 | 0.0175 | 0.1 | 0.2 | 0.8 | 0.7 | 0.49 |
| heavy_rain | 0.105 | #5f6d78 x0.287 | 0.03 | 0.0 | 0.35 | 1.0 | 0.9 | 0.35 |
| storm | 0.035 | #3f4c57 x0.205 | 0.04 | -0.1 | 0.5 | 1.0 | 1.0 | 0.28 |
| snow | 0.63 | #cdd9e6 x0.41 | 0.015 | 0.3 | 0.35 | 0.9 | 0.85 | 0.56 |

Room extras: `gramophone_warmth`.

### Charms and Divination Classroom

*daylight on the charms side, colored glass lamps on the other.*

Factors: window 0.6, candle 0.8, lamp 1.0, fog 0.6.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.36 | #8fa3b8 x0.266 | 0.0072 | 0.0 | 0.25 | 0.48 | 0.2 | 0.48 |
| morning | 1.08 | #c9d6df x0.342 | 0.0048 | 0.2 | 0.2 | 0.2 | 0.3 | 0.54 |
| golden_hour | 1.44 | #d9a77a x0.304 | 0.0084 | 0.3 | 0.5 | 0.56 | 0.6 | 0.6 |
| dusk | 0.54 | #6f7fa3 x0.228 | 0.012 | 0.1 | 0.45 | 0.72 | 0.8 | 0.48 |
| night | 0.0 | #2c3a5a x0.137 | 0.009 | 0.0 | 0.4 | 0.8 | 0.9 | 0.36 |
| drizzle | 0.3 | #9aa8b2 x0.38 | 0.021 | 0.1 | 0.2 | 0.64 | 0.7 | 0.42 |
| heavy_rain | 0.09 | #5f6d78 x0.266 | 0.036 | 0.0 | 0.35 | 0.8 | 0.9 | 0.3 |
| storm | 0.03 | #3f4c57 x0.19 | 0.048 | -0.1 | 0.5 | 0.8 | 1.0 | 0.24 |
| snow | 0.54 | #cdd9e6 x0.38 | 0.018 | 0.3 | 0.35 | 0.72 | 0.85 | 0.48 |

### Baths

*warm steam catching the light in stone and water.*

Factors: window 0.8, candle 1.1, lamp 0.4, fog 1.3.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.48 | #8fa3b8 x0.308 | 0.0156 | 0.0 | 0.25 | 0.66 | 0.08 | 0.64 |
| morning | 1.44 | #c9d6df x0.396 | 0.0104 | 0.2 | 0.2 | 0.275 | 0.12 | 0.72 |
| golden_hour | 1.92 | #d9a77a x0.352 | 0.0182 | 0.3 | 0.5 | 0.77 | 0.24 | 0.8 |
| dusk | 0.72 | #6f7fa3 x0.264 | 0.026 | 0.1 | 0.45 | 0.99 | 0.32 | 0.64 |
| night | 0.0 | #2c3a5a x0.158 | 0.0195 | 0.0 | 0.4 | 1.0 | 0.36 | 0.48 |
| drizzle | 0.4 | #9aa8b2 x0.44 | 0.0455 | 0.1 | 0.2 | 0.88 | 0.28 | 0.56 |
| heavy_rain | 0.12 | #5f6d78 x0.308 | 0.078 | 0.0 | 0.35 | 1.0 | 0.36 | 0.4 |
| storm | 0.04 | #3f4c57 x0.22 | 0.104 | -0.1 | 0.5 | 1.0 | 0.4 | 0.32 |
| snow | 0.72 | #cdd9e6 x0.44 | 0.039 | 0.3 | 0.35 | 0.99 | 0.34 | 0.64 |

Room extras: `colored_water_tint`.

### Elenwë's Room

*soft and close, with cedar and fern at the window.*

Factors: window 0.7, candle 1.0, lamp 0.6, fog 0.7.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.42 | #8fa3b8 x0.287 | 0.0084 | 0.0 | 0.25 | 0.6 | 0.12 | 0.56 |
| morning | 1.26 | #c9d6df x0.369 | 0.0056 | 0.2 | 0.2 | 0.25 | 0.18 | 0.63 |
| golden_hour | 1.68 | #d9a77a x0.328 | 0.0098 | 0.3 | 0.5 | 0.7 | 0.36 | 0.7 |
| dusk | 0.63 | #6f7fa3 x0.246 | 0.014 | 0.1 | 0.45 | 0.9 | 0.48 | 0.56 |
| night | 0.0 | #2c3a5a x0.148 | 0.0105 | 0.0 | 0.4 | 1.0 | 0.54 | 0.42 |
| drizzle | 0.35 | #9aa8b2 x0.41 | 0.0245 | 0.1 | 0.2 | 0.8 | 0.42 | 0.49 |
| heavy_rain | 0.105 | #5f6d78 x0.287 | 0.042 | 0.0 | 0.35 | 1.0 | 0.54 | 0.35 |
| storm | 0.035 | #3f4c57 x0.205 | 0.056 | -0.1 | 0.5 | 1.0 | 0.6 | 0.28 |
| snow | 0.63 | #cdd9e6 x0.41 | 0.021 | 0.3 | 0.35 | 0.9 | 0.51 | 0.56 |

### Headmaster's Office

*sea light on the brass instruments and a green banker's lamp.*

Factors: window 0.8, candle 0.6, lamp 1.0, fog 0.6.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.48 | #8fa3b8 x0.308 | 0.0072 | 0.0 | 0.25 | 0.36 | 0.2 | 0.64 |
| morning | 1.44 | #c9d6df x0.396 | 0.0048 | 0.2 | 0.2 | 0.15 | 0.3 | 0.72 |
| golden_hour | 1.92 | #d9a77a x0.352 | 0.0084 | 0.3 | 0.5 | 0.42 | 0.6 | 0.8 |
| dusk | 0.72 | #6f7fa3 x0.264 | 0.012 | 0.1 | 0.45 | 0.54 | 0.8 | 0.64 |
| night | 0.0 | #2c3a5a x0.158 | 0.009 | 0.0 | 0.4 | 0.6 | 0.9 | 0.48 |
| drizzle | 0.4 | #9aa8b2 x0.44 | 0.021 | 0.1 | 0.2 | 0.48 | 0.7 | 0.56 |
| heavy_rain | 0.12 | #5f6d78 x0.308 | 0.036 | 0.0 | 0.35 | 0.6 | 0.9 | 0.4 |
| storm | 0.04 | #3f4c57 x0.22 | 0.048 | -0.1 | 0.5 | 0.6 | 1.0 | 0.32 |
| snow | 0.72 | #cdd9e6 x0.44 | 0.018 | 0.3 | 0.35 | 0.54 | 0.85 | 0.64 |

### Potion Lab

*a lab of colored steam, slit windows and cauldron glow.*

Factors: window 0.3, candle 0.5, lamp 0.4, fog 0.5.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.18 | #8fa3b8 x0.203 | 0.006 | 0.0 | 0.25 | 0.3 | 0.08 | 0.24 |
| morning | 0.54 | #c9d6df x0.261 | 0.004 | 0.2 | 0.2 | 0.125 | 0.12 | 0.27 |
| golden_hour | 0.72 | #d9a77a x0.232 | 0.007 | 0.3 | 0.5 | 0.35 | 0.24 | 0.3 |
| dusk | 0.27 | #6f7fa3 x0.174 | 0.01 | 0.1 | 0.45 | 0.45 | 0.32 | 0.24 |
| night | 0.0 | #2c3a5a x0.104 | 0.0075 | 0.0 | 0.4 | 0.5 | 0.36 | 0.18 |
| drizzle | 0.15 | #9aa8b2 x0.29 | 0.0175 | 0.1 | 0.2 | 0.4 | 0.28 | 0.21 |
| heavy_rain | 0.045 | #5f6d78 x0.203 | 0.03 | 0.0 | 0.35 | 0.5 | 0.36 | 0.15 |
| storm | 0.015 | #3f4c57 x0.145 | 0.04 | -0.1 | 0.5 | 0.5 | 0.4 | 0.12 |
| snow | 0.27 | #cdd9e6 x0.29 | 0.015 | 0.3 | 0.35 | 0.45 | 0.34 | 0.24 |

Room extras: `cauldron_glow`.

### Greenhouse (West Tower top)

*a glass dome of sky and plants, glowing when the weather turns.*

Factors: window 1.4, candle 0.5, lamp 0.3, fog 0.9.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.84 | #8fa3b8 x0.434 | 0.0108 | 0.0 | 0.25 | 0.3 | 0.06 | 1.0 |
| morning | 2.52 | #c9d6df x0.558 | 0.0072 | 0.2 | 0.2 | 0.125 | 0.09 | 1.0 |
| golden_hour | 3.36 | #d9a77a x0.496 | 0.0126 | 0.3 | 0.5 | 0.35 | 0.18 | 1.0 |
| dusk | 1.26 | #6f7fa3 x0.372 | 0.018 | 0.1 | 0.45 | 0.45 | 0.24 | 1.0 |
| night | 0.0 | #2c3a5a x0.223 | 0.0135 | 0.0 | 0.4 | 0.5 | 0.27 | 0.84 |
| drizzle | 0.7 | #9aa8b2 x0.62 | 0.0315 | 0.1 | 0.2 | 0.4 | 0.21 | 0.98 |
| heavy_rain | 0.21 | #5f6d78 x0.434 | 0.054 | 0.0 | 0.35 | 0.5 | 0.27 | 0.7 |
| storm | 0.07 | #3f4c57 x0.31 | 0.072 | -0.1 | 0.5 | 0.5 | 0.3 | 0.56 |
| snow | 1.26 | #cdd9e6 x0.62 | 0.027 | 0.3 | 0.35 | 0.45 | 0.255 | 1.0 |

### Observatory (East Tower top)

*brass and velvet darkness under a turning sky.*

Factors: window 0.9, candle 0.4, lamp 0.3, fog 0.8.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.54 | #8fa3b8 x0.329 | 0.0096 | 0.0 | 0.25 | 0.24 | 0.06 | 0.72 |
| morning | 1.62 | #c9d6df x0.423 | 0.0064 | 0.2 | 0.2 | 0.1 | 0.09 | 0.81 |
| golden_hour | 2.16 | #d9a77a x0.376 | 0.0112 | 0.3 | 0.5 | 0.28 | 0.18 | 0.9 |
| dusk | 0.81 | #6f7fa3 x0.282 | 0.016 | 0.1 | 0.45 | 0.36 | 0.24 | 0.72 |
| night | 0.0 | #2c3a5a x0.169 | 0.012 | 0.0 | 0.4 | 0.4 | 0.27 | 0.54 |
| drizzle | 0.45 | #9aa8b2 x0.47 | 0.028 | 0.1 | 0.2 | 0.32 | 0.21 | 0.63 |
| heavy_rain | 0.135 | #5f6d78 x0.329 | 0.048 | 0.0 | 0.35 | 0.4 | 0.27 | 0.45 |
| storm | 0.045 | #3f4c57 x0.235 | 0.064 | -0.1 | 0.5 | 0.4 | 0.3 | 0.36 |
| snow | 0.81 | #cdd9e6 x0.47 | 0.024 | 0.3 | 0.35 | 0.36 | 0.255 | 0.72 |

Room extras: `red_candles`.

### The Lantern Nook (secret)

*a golden lantern cave with one round window onto the library.*

Factors: window 0.25, candle 1.0, lamp 0.9, fog 0.3.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.15 | #8fa3b8 x0.193 | 0.0036 | 0.0 | 0.25 | 0.6 | 0.18 | 0.2 |
| morning | 0.45 | #c9d6df x0.248 | 0.0024 | 0.2 | 0.2 | 0.25 | 0.27 | 0.225 |
| golden_hour | 0.6 | #d9a77a x0.22 | 0.0042 | 0.3 | 0.5 | 0.7 | 0.54 | 0.25 |
| dusk | 0.225 | #6f7fa3 x0.165 | 0.006 | 0.1 | 0.45 | 0.9 | 0.72 | 0.2 |
| night | 0.0 | #2c3a5a x0.099 | 0.0045 | 0.0 | 0.4 | 1.0 | 0.81 | 0.15 |
| drizzle | 0.125 | #9aa8b2 x0.275 | 0.0105 | 0.1 | 0.2 | 0.8 | 0.63 | 0.175 |
| heavy_rain | 0.037 | #5f6d78 x0.193 | 0.018 | 0.0 | 0.35 | 1.0 | 0.81 | 0.125 |
| storm | 0.013 | #3f4c57 x0.138 | 0.024 | -0.1 | 0.5 | 1.0 | 0.9 | 0.1 |
| snow | 0.225 | #cdd9e6 x0.275 | 0.009 | 0.3 | 0.35 | 0.9 | 0.765 | 0.2 |

### The Attic Loft (secret)

*round windows throwing beams across trunks and candles in jars.*

Factors: window 0.9, candle 0.9, lamp 0.2, fog 0.8.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.54 | #8fa3b8 x0.329 | 0.0096 | 0.0 | 0.25 | 0.54 | 0.04 | 0.72 |
| morning | 1.62 | #c9d6df x0.423 | 0.0064 | 0.2 | 0.2 | 0.225 | 0.06 | 0.81 |
| golden_hour | 2.16 | #d9a77a x0.376 | 0.0112 | 0.3 | 0.5 | 0.63 | 0.12 | 0.9 |
| dusk | 0.81 | #6f7fa3 x0.282 | 0.016 | 0.1 | 0.45 | 0.81 | 0.16 | 0.72 |
| night | 0.0 | #2c3a5a x0.169 | 0.012 | 0.0 | 0.4 | 0.9 | 0.18 | 0.54 |
| drizzle | 0.45 | #9aa8b2 x0.47 | 0.028 | 0.1 | 0.2 | 0.72 | 0.14 | 0.63 |
| heavy_rain | 0.135 | #5f6d78 x0.329 | 0.048 | 0.0 | 0.35 | 0.9 | 0.18 | 0.45 |
| storm | 0.045 | #3f4c57 x0.235 | 0.064 | -0.1 | 0.5 | 0.9 | 0.2 | 0.36 |
| snow | 0.81 | #cdd9e6 x0.47 | 0.024 | 0.3 | 0.35 | 0.81 | 0.17 | 0.72 |

### The Catacomb Reading Chamber (secret)

*hushed candlelight, with runes that glow when a spell is spoken.*

Factors: window 0.0, candle 1.2, lamp 0.0, fog 0.0.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.0 | #8fa3b8 x0.14 | 0.0 | 0.0 | 0.25 | 0.72 | 0.0 | 0.0 |
| morning | 0.0 | #c9d6df x0.18 | 0.0 | 0.2 | 0.2 | 0.3 | 0.0 | 0.0 |
| golden_hour | 0.0 | #d9a77a x0.16 | 0.0 | 0.3 | 0.5 | 0.84 | 0.0 | 0.0 |
| dusk | 0.0 | #6f7fa3 x0.12 | 0.0 | 0.1 | 0.45 | 1.0 | 0.0 | 0.0 |
| night | 0.0 | #2c3a5a x0.072 | 0.0 | 0.0 | 0.4 | 1.0 | 0.0 | 0.0 |
| drizzle | 0.0 | #9aa8b2 x0.2 | 0.0 | 0.1 | 0.2 | 0.96 | 0.0 | 0.0 |
| heavy_rain | 0.0 | #5f6d78 x0.14 | 0.0 | 0.0 | 0.35 | 1.0 | 0.0 | 0.0 |
| storm | 0.0 | #3f4c57 x0.1 | 0.0 | -0.1 | 0.5 | 1.0 | 0.0 | 0.0 |
| snow | 0.0 | #cdd9e6 x0.2 | 0.0 | 0.3 | 0.35 | 1.0 | 0.0 | 0.0 |

Room extras: `rune_glow`.

### Fountain Courtyard

*open sky, the fountain's sound and lanterns along the walls.*

Factors: window 1.0, candle 0.2, lamp 0.6, fog 1.0.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.6 | #8fa3b8 x0.35 | 0.012 | 0.0 | 0.25 | 0.12 | 0.12 | 0.8 |
| morning | 1.8 | #c9d6df x0.45 | 0.008 | 0.2 | 0.2 | 0.05 | 0.18 | 0.9 |
| golden_hour | 2.4 | #d9a77a x0.4 | 0.014 | 0.3 | 0.5 | 0.14 | 0.36 | 1.0 |
| dusk | 0.9 | #6f7fa3 x0.3 | 0.02 | 0.1 | 0.45 | 0.18 | 0.48 | 0.8 |
| night | 0.0 | #2c3a5a x0.18 | 0.015 | 0.0 | 0.4 | 0.2 | 0.54 | 0.6 |
| drizzle | 0.5 | #9aa8b2 x0.5 | 0.035 | 0.1 | 0.2 | 0.16 | 0.42 | 0.7 |
| heavy_rain | 0.15 | #5f6d78 x0.35 | 0.06 | 0.0 | 0.35 | 0.2 | 0.54 | 0.5 |
| storm | 0.05 | #3f4c57 x0.25 | 0.08 | -0.1 | 0.5 | 0.2 | 0.6 | 0.4 |
| snow | 0.9 | #cdd9e6 x0.5 | 0.03 | 0.3 | 0.35 | 0.18 | 0.51 | 0.8 |

### Tree Courtyard

*under the big tree, with fog moving through the trunks.*

Factors: window 1.0, candle 0.3, lamp 0.4, fog 1.1.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.6 | #8fa3b8 x0.35 | 0.0132 | 0.0 | 0.25 | 0.18 | 0.08 | 0.8 |
| morning | 1.8 | #c9d6df x0.45 | 0.0088 | 0.2 | 0.2 | 0.075 | 0.12 | 0.9 |
| golden_hour | 2.4 | #d9a77a x0.4 | 0.0154 | 0.3 | 0.5 | 0.21 | 0.24 | 1.0 |
| dusk | 0.9 | #6f7fa3 x0.3 | 0.022 | 0.1 | 0.45 | 0.27 | 0.32 | 0.8 |
| night | 0.0 | #2c3a5a x0.18 | 0.0165 | 0.0 | 0.4 | 0.3 | 0.36 | 0.6 |
| drizzle | 0.5 | #9aa8b2 x0.5 | 0.0385 | 0.1 | 0.2 | 0.24 | 0.28 | 0.7 |
| heavy_rain | 0.15 | #5f6d78 x0.35 | 0.066 | 0.0 | 0.35 | 0.3 | 0.36 | 0.5 |
| storm | 0.05 | #3f4c57 x0.25 | 0.088 | -0.1 | 0.5 | 0.3 | 0.4 | 0.4 |
| snow | 0.9 | #cdd9e6 x0.5 | 0.033 | 0.3 | 0.35 | 0.27 | 0.34 | 0.8 |

### Your Bedroom (under the roof)

*the bay window, the starry ceiling and the bed at the center.*

Factors: window 0.8, candle 1.0, lamp 0.6, fog 0.7.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.48 | #8fa3b8 x0.308 | 0.0084 | 0.0 | 0.25 | 0.6 | 0.12 | 0.64 |
| morning | 1.44 | #c9d6df x0.396 | 0.0056 | 0.2 | 0.2 | 0.25 | 0.18 | 0.72 |
| golden_hour | 1.92 | #d9a77a x0.352 | 0.0098 | 0.3 | 0.5 | 0.7 | 0.36 | 0.8 |
| dusk | 0.72 | #6f7fa3 x0.264 | 0.014 | 0.1 | 0.45 | 0.9 | 0.48 | 0.64 |
| night | 0.0 | #2c3a5a x0.158 | 0.0105 | 0.0 | 0.4 | 1.0 | 0.54 | 0.48 |
| drizzle | 0.4 | #9aa8b2 x0.44 | 0.0245 | 0.1 | 0.2 | 0.8 | 0.42 | 0.56 |
| heavy_rain | 0.12 | #5f6d78 x0.308 | 0.042 | 0.0 | 0.35 | 1.0 | 0.54 | 0.4 |
| storm | 0.04 | #3f4c57 x0.22 | 0.056 | -0.1 | 0.5 | 1.0 | 0.6 | 0.32 |
| snow | 0.72 | #cdd9e6 x0.44 | 0.021 | 0.3 | 0.35 | 0.9 | 0.51 | 0.64 |

Room extras: `starry_ceiling`.

### Tower Landings (West and East)

*stone stairwells with slit windows open to the weather.*

Factors: window 0.9, candle 0.6, lamp 0.4, fog 1.0.

| Preset | Sun intensity | Ambient | Fog density | Exposure EV | Bloom | Candle | Lamp | Window glow |
|---|---|---|---|---|---|---|---|---|
| dawn | 0.54 | #8fa3b8 x0.329 | 0.012 | 0.0 | 0.25 | 0.36 | 0.08 | 0.72 |
| morning | 1.62 | #c9d6df x0.423 | 0.008 | 0.2 | 0.2 | 0.15 | 0.12 | 0.81 |
| golden_hour | 2.16 | #d9a77a x0.376 | 0.014 | 0.3 | 0.5 | 0.42 | 0.24 | 0.9 |
| dusk | 0.81 | #6f7fa3 x0.282 | 0.02 | 0.1 | 0.45 | 0.54 | 0.32 | 0.72 |
| night | 0.0 | #2c3a5a x0.169 | 0.015 | 0.0 | 0.4 | 0.6 | 0.36 | 0.54 |
| drizzle | 0.45 | #9aa8b2 x0.47 | 0.035 | 0.1 | 0.2 | 0.48 | 0.28 | 0.63 |
| heavy_rain | 0.135 | #5f6d78 x0.329 | 0.06 | 0.0 | 0.35 | 0.6 | 0.36 | 0.45 |
| storm | 0.045 | #3f4c57 x0.235 | 0.08 | -0.1 | 0.5 | 0.6 | 0.4 | 0.36 |
| snow | 0.81 | #cdd9e6 x0.47 | 0.03 | 0.3 | 0.35 | 0.54 | 0.34 | 0.72 |

## Notes

- The Rain Room (pocket room) is not included: it is always soft silver rain-light by design.
- Sky HDRI values are categories. Pick a CC0 Poly Haven HDRI that matches each category when wiring the scene; exact filenames still need checking against the assets in the repo.
- Candle and lamp values are multipliers capped at 1.0, so floating candles and cellar candles stay bright without blowing out.
- Storm sets `lightning: true`; the engine should flash the window glow roughly every 8 to 20 seconds.
- Night keeps the sun at intensity 0 and uses the moon only where a room has windows.

## Build status (audit 2026-11-28)

No room page loads `data/lighting-presets.json` yet. It defines nine presets (dawn, morning, golden_hour, dusk, night, drizzle, heavy_rain, storm, snow), which does not match the bible's eight states (midday, moonlight, candle-only, firelight and stormlight have no keys). See [bible implementation audit](bible-implementation-audit.md).
