class_name PlayerLanternStrategy
extends BaseUpgradeStrategy

## Light up a bigger circle around the player at night and in dark levels. Stacks.
const upgrade_text: String = "Lantern"
## How much to add to the radius of the light around the player [px; a tile is 16]
@export_range(0.0, 300.0, 1.0, "or_greater") var radius_increase: float = 48.0
## Tone and brightness of the whole circle of light once the player has this.
## White shows the world in its normal colors; darker is dimmer.
@export_color_no_alpha var light_color: Color = Color(0.82, 0.67, 0.47)
