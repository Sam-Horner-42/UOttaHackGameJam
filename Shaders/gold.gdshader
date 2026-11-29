shader_type canvas_item;
// Turns a sprite into shiny gold: keeps how light or dark each pixel is,
// recolours it from dark gold to bright gold, and adds a moving shine.

uniform vec3 dark_gold = vec3(0.45, 0.30, 0.02);
uniform vec3 light_gold = vec3(1.0, 0.92, 0.45);
// How fast the shine sweeps across.
uniform float shine_speed = 1.5;

void fragment() {
	vec4 c = COLOR;  // sprite colour (already multiplied by modulate)
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 gold = mix(dark_gold, light_gold, clamp(lum * 1.6, 0.0, 1.0));
	// A diagonal band of light that moves across the sprite.
	float band = sin((UV.x + UV.y) * 12.0 - TIME * shine_speed * 6.0);
	gold += vec3(0.25) * smoothstep(0.85, 1.0, band);
	COLOR = vec4(gold, c.a);
}
