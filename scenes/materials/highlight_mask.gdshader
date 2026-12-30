shader_type spatial;
// First pass of the outline: marks the visible shape without drawing it.
render_mode unshaded, depth_draw_never, shadows_disabled;
stencil_mode write, compare_always, 1;

void fragment() {
	ALPHA = 0.0;
}
