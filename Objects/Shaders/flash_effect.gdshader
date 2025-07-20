shader_type canvas_item;
//uniform float scale : hint_range(0.1, 10) = 2.0;
uniform vec4 color : source_color;
uniform float flashState : hint_range(0, 1) = 0.5;

// Called for every pixel the material is visible on.
void fragment() {
	vec4 pixelColor = texture(TEXTURE, UV);
	//COLOR = pixelColor;  // set to what it already is (does nothing)
	
	// Convert to true greyscale, and modulate with a given color. Better than built-in modulate allegedly.
	//float brightness = 0.299 * pixelColor.r + 0.587 * pixelColor.g + 0.114 * pixelColor.b;
	//vec4 greyScale = vec4(brightness, brightness, brightness, pixelColor.a);
	//COLOR = greyScale * color;
	
	// Interpolate to cause flash effect.
	COLOR = mix(pixelColor, color, flashState);
	COLOR.a *= pixelColor.a;  // preserve transparency
}

