// The light bars and what they throw on the wall must stutter together.

// Steady, except for a short stutter every few seconds.
float wall_flicker(float time) {
	float moment = fract(time / 7.0);
	float stutter = step(0.86, moment) * step(0.5, fract(sin(floor(time * 14.0) * 12.9898) * 43758.5));
	return 1.0 - 0.8 * stutter;
}
