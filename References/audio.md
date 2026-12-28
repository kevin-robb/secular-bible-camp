# Audio

Everything is set up in the inspector, and only file *paths* are stored: an audio file is loaded when it plays.

## Registry

- Sound effects: `Resources/Audio/Sounds/*.tres` (`SoundEffect`)
- Music, ambience, weather: `Resources/Audio/Tracks/*.tres` (`AudioTrack`)

Saving a resource there registers it under its file name (see `AudioRegistry`). In debug builds, missing files are
reported at startup.

## Setting up sounds in the inspector

Sound and track properties have an extra row with ▶ / ■. Drop audio files from the FileSystem dock on it:

- on a sound: adds the files as random choices. If the property uses a shared sound from the registry, it's replaced by
  a new one, so the shared one doesn't change for everything else.
- on a list of tracks: adds an entry per file. The channel is guessed from the folder, so check it.
- on *Animation Sounds*: adds an entry; then set its animation and frame.

You can also drag a `.tres` from the registry onto the normal property.

| What | Where |
| --- | --- |
| Item pickup | `Item.pickup_sound`; empty = `item_pickup`, or `upgrade_pickup` for upgrades |
| Weapon use | `WeaponStats.sound_effect`; empty = `player_shoot` |
| Entity | `EntityStats` > Sounds: idle (random interval), aggro, hurt, death, interact, animation frames |
| Level tracks | `LevelStats.tracks` |
| Biome tracks | `BiomeStats.tracks`; replace the level's, per channel, while the player is there |

## Tracks

Music, ambience, and weather each play one track at a time. A random track that fits the time of day and weather is
picked. It fades into another shortly before it ends, or into itself if there's no other.

- Fade time: `crossfade_time` in the developer settings, or `AudioTrack.crossfade_time` for one track
- Hours: `day_hour`, `night_hour`, `dawn_length`, `dusk_length` in the developer settings

## File size

Audio is most of the size of the exported game. `Resources/Audio/Ambience` has smaller copies of the ambience and rain in
Assets, made with `ffmpeg -i in.mp3 -vn -c:a libvorbis -q:a 2 out.ogg`.

## Limits

Sounds over a limit are skipped: `max_sounds`, `max_pickup_sounds`, and `max_entity_sounds` in the developer settings
(Options > Developer Settings), and `max_simultaneous` and `min_interval` per `SoundEffect`. `important` sounds cut off another one instead. A limiter on the Master bus prevents
clipping.

## Code

```gdscript
SoundManager.play(sound)                  # everywhere
SoundManager.play_at(sound, position)     # in the world, quieter farther away
SoundManager.play_name(&"twig_snap")      # from the registry
```

All of these return null if the sound was skipped, so don't `await` their `finished` signal without checking.

Console: `play {sound}`, `tracks`, `weather {clear|rain}`, plus the existing time commands.
