shader_type canvas_item;
// Green screen remover. Pixels that are much greener than they are red or
// blue become transparent. A soft edge keeps outlines smooth, and "spill"
// removes the green glow left on the edges of things.

// How much greener than red/blue a pixel must be to start fading out.
uniform float threshold : hint_range(0.0, 1.0) = 0.15;
// How wide the fade from solid to transparent is. Bigger = softer edges.
uniform float softness : hint_range(0.001, 1.0) = 0.15;
// Remove green tint from the edges that stay visible.
uniform bool remove_spill = true;

void fragment() {
	vec4 c = COLOR;  // the video frame (already multiplied by modulate)
	float greenness = c.g - max(c.r, c.b);
	float keep = 1.0 - smoothstep(threshold, threshold + softness, greenness);
	if (remove_spill) {
		c.g = min(c.g, max(c.r, c.b) + 0.05);
	}
	COLOR = vec4(c.rgb, c.a * keep);
}
