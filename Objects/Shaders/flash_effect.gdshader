shader_type canvas_item;
// See SpriteEffects, which sets these
uniform vec4 color : source_color;
uniform float flashState : hint_range(0, 1) = 0.0;
uniform float exposure : hint_range(0, 1) = 1.0;

void fragment() {
	vec4 pixelColor = texture(TEXTURE, UV);
	// Interpolate to cause flash effect.
	COLOR = mix(pixelColor, color, flashState);
	COLOR.a *= pixelColor.a;  // preserve transparency
}

// Same as without this function, except for "exposure"
void light() {
	LIGHT = vec4(LIGHT_COLOR.rgb * LIGHT_ENERGY * COLOR.rgb, LIGHT_COLOR.a * exposure);
}
