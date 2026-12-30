shader_type spatial;
// The ground, trees and houses. What stands between the camera and the lord gets holes, so that he can always be seen.
render_mode cull_back, diffuse_lambert, specular_disabled;

uniform vec3 lord = vec3(0.0);
uniform float hole = 2.6; // how wide

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// the camera of the shadows has no perspective: shadows stay whole
	if (PROJECTION_MATRIX[3][3] < 0.5 && place.y > 0.45) {
		vec3 to = lord - CAMERA_POSITION_WORLD;
		float along = dot(place - CAMERA_POSITION_WORLD, to) / dot(to, to);
		float aside = length(place - CAMERA_POSITION_WORLD - to * along);
		if (along < 0.96 && aside < hole) {
			ivec2 dot_at = ivec2(FRAGCOORD.xy / 2.0) % 2;
			if (aside < hole - 0.6 ? dot_at != ivec2(0) : dot_at.x == dot_at.y) {
				discard;
			}
		}
	}
	ALBEDO = pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4));
	ROUGHNESS = 1.0;
}
