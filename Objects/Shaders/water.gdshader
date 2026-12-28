shader_type canvas_item;
// Covers any area with an animated water tile, where each tile starts at a random frame (see WaterSurface)

// The frames, side by side
uniform sampler2D frames : filter_nearest;
uniform int frame_count = 4;
uniform float frames_per_second = 2.0;

varying vec2 pos;

void vertex() {
	pos = VERTEX;
}

void fragment() {
	vec2 size = vec2(textureSize(frames, 0));
	size.x /= float(frame_count);
	vec2 tile = floor(pos / size);
	float start = fract(sin(dot(mod(tile, 512.0), vec2(12.9898, 78.233))) * 43758.5453);
	float frame = floor(mod(TIME * frames_per_second + start * float(frame_count), float(frame_count)));
	vec2 pixel = floor(pos - tile * size);
	COLOR = texelFetch(frames, ivec2(int(pixel.x + frame * size.x), int(pixel.y)), 0);
}
