shader_type spatial;
// One zombie of the horde. HordeView writes a body only when it thinks (every Horde.PERIOD); in between this shader moves
// it from its old place to the new one, swings its limbs and lays it down in the pile.
// Mesh: UV.x = bone (0 body, 1 head, 2-3 arms, 4-5 legs), UV.y = colour in the palette, UV2 = height and depth of the joint.
// COLOR = (look 0..1, gait, pose, yaw / TAU); INSTANCE_CUSTOM = (old place - new place, old yaw - new yaw).
render_mode cull_back, diffuse_lambert, specular_disabled;

const int SLICES = 8;
uniform float now;
uniform float period = 0.1333;
uniform float slice_start[SLICES];
uniform vec3 skins[4] : source_color;
uniform vec3 shirts[5] : source_color;
uniform vec3 trousers[3] : source_color;
uniform vec3 fixed_colors[6] : source_color; // bone, dark, white of the eye, shoe, hair, iron

varying flat vec3 paint;

mat3 around_x(float a) {
	float s = sin(a);
	float c = cos(a);
	return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c));
}

mat3 around_y(float a) {
	float s = sin(a);
	float c = cos(a);
	return mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));
}

mat3 around_z(float a) {
	float s = sin(a);
	float c = cos(a);
	return mat3(vec3(c, s, 0.0), vec3(-s, c, 0.0), vec3(0.0, 0.0, 1.0));
}

float some(float look, float n) {
	return fract(look * 97.31 + n * 0.6180);
}

void vertex() {
	float look = COLOR.r;
	float gait = COLOR.g;
	float pose = COLOR.b;
	float back = 1.0 - clamp((now - slice_start[INSTANCE_ID % SLICES]) / period, 0.0, 1.0);
	int bone = int(UV.x + 0.5);
	int tint = int(UV.y + 0.5);
	bool zbyszek = INSTANCE_ID == 0;

	float beat = now * mix(6.0, 9.0, some(look, 1.0)) + look * 40.0;
	float swing = sin(beat) * gait;
	float lying = smoothstep(0.5, 1.0, pose);
	float climbing = smoothstep(0.1, 0.35, pose) * (1.0 - lying);
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	vec3 joint = vec3(0.0, UV2.x, UV2.y);
	mat3 turn = mat3(1.0);
	float hop = 0.0;
	if (bone == 1) {
		turn = around_z(0.25 * sin(now * 1.3 + look * 50.0) + 0.3 * (some(look, 2.0) - 0.5)) * around_x(-0.6 * lying);
		// now and then a head jumps up and turns around
		float t = fract(now * 0.07 + look * 13.0) * 16.0;
		if (t < 1.0 && lying < 0.5) {
			hop = sin(t * PI) * 0.6;
			turn = around_y(t * TAU) * turn;
		}
	} else if (bone == 2 || bone == 3) {
		float side = bone == 2 ? 1.0 : -1.0;
		// stretched ahead; up while climbing; waving in the pile
		turn = around_x(sin(now * 2.0 + side + look * 30.0) * 0.18 - climbing * (0.9 + 0.5 * sin(beat + side * 1.5))
			- lying * (1.0 + 0.7 * sin(now * mix(2.0, 5.0, some(look, 3.0)) + side * 2.0)));
	} else if (bone >= 4) {
		float side = bone == 4 ? 1.0 : -1.0;
		turn = around_x(side * swing * 0.6 + lying * side * 0.35 + climbing * side * 0.5 * sin(beat));
	}
	p = turn * (p - joint) + joint;
	p.y += hop;
	n = turn * n;
	// what this one does not have: a pot (only Zbyszek), hair, a hand lost somewhere
	if ((tint == 14 && !zbyszek) || (tint == 13 && (zbyszek || some(look, 4.0) < 0.35)) || (bone == 3 && some(look, 5.0) < 0.12)) {
		p = joint;
	}
	// the whole body: leans ahead while walking, falls on its face in the pile
	float middle = 0.8;
	mat3 body = around_z(sin(beat) * 0.08 * gait) * around_x(0.1 + climbing * 0.35 + lying * 1.2);
	p = body * (p - vec3(0.0, middle * lying, 0.0));
	n = body * n;
	p.y += abs(cos(beat)) * 0.05 * gait + 0.25 * lying;
	p *= mix(0.92, 1.1, some(look, 6.0));
	mat3 yaw = around_y(COLOR.a * TAU + INSTANCE_CUSTOM.w * back);
	VERTEX = yaw * p + INSTANCE_CUSTOM.xyz * back;
	NORMAL = yaw * n;

	if (tint < 2) {
		paint = skins[int(some(look, 7.0) * 3.99)] * (tint == 1 ? 0.62 : 1.0);
	} else if (tint < 4) {
		paint = shirts[int(some(look, 8.0) * 4.99)] * (tint == 3 ? 0.65 : 1.0);
	} else if (tint < 6) {
		paint = trousers[int(some(look, 9.0) * 2.99)];
	} else {
		paint = fixed_colors[clamp(tint - 9, 0, 5)];
	}
}

void fragment() {
	ALBEDO = paint;
	ROUGHNESS = 1.0;
}
