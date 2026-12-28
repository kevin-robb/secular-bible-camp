class_name PlayerFlashlightStrategy
extends BaseUpgradeStrategy

## Light up a cone in the direction the player is facing, at night and in dark levels.
## With several flashlights, the widest arc and longest distance are used.
const upgrade_text: String = "Flashlight"
## Total angle of the cone [degrees]
@export_range(1.0, 360.0, 1.0) var arc_width_deg: float = 50.0
## How far the light reaches [px; a tile is 16]
@export_range(0.0, 500.0, 1.0, "or_greater") var distance: float = 200.0
## Tone and brightness of the cone. White shows the world in its normal colors; darker is dimmer.
@export_color_no_alpha var light_color: Color = Color(0.92, 0.84, 0.68)
