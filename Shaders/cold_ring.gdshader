// A blue ring around the edges of the screen that shows how cold the player is.
// Put it on a full-screen ColorRect. cold_overlay.gd sets "amount" and "aspect".
shader_type canvas_item;

// How cold it is: 0 = no ring, 1 = the ring at its thickest and strongest.
uniform float amount : hint_range(0.0, 1.0) = 0.0;
// Screen width / height, so the ring is equally thick on every side.
uniform float aspect = 1.7778;
// Colour of the ring. Alpha is how strong it is at the very edge at full cold.
uniform vec4 ring_color : source_color = vec4(0.25, 0.55, 1.0, 0.9);
// How far in from the edges the ring reaches at full cold, as a fraction of screen height.
uniform float max_thickness : hint_range(0.0, 0.5) = 0.3;
// How far in the ring already reaches when it first appears, so it shows right away.
uniform float min_thickness : hint_range(0.0, 0.5) = 0.06;
// Roundness of the ring's inner corners, as a fraction of screen height.
uniform float corner_radius : hint_range(0.0, 0.5) = 0.15;

// Distance from point p to a rounded box of half-size b: negative inside, positive outside.
float rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	// Position from the screen centre, with width stretched to match height units.
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
	vec2 half_screen = vec2(0.5 * aspect, 0.5);

	float thickness = mix(min_thickness, max_thickness, amount);
	vec2 inner = max(half_screen - thickness, vec2(0.001));
	float r = min(corner_radius, min(inner.x, inner.y));
	float d = rounded_box(p, inner, r);  // 0 at the ring's inner edge, grows toward the screen edge

	// 0 at the inner edge, 1 at the screen edge, eased so it fades in softly.
	float t = smoothstep(0.0, 1.0, clamp(d / thickness, 0.0, 1.0));
	float strength = ring_color.a * mix(0.4, 1.0, amount) * step(0.001, amount);
	COLOR = vec4(ring_color.rgb, t * strength);
}
