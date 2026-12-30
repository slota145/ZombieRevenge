shader_type spatial;
// One body of a crowd: an undead or one of the living. CrowdView writes a body only when it thinks (every Crowd.PERIOD);
// in between this shader moves it from its old place to the new one and swings its limbs.
// Mesh: UV.x = bone (0 body, 1 head, 2-3 arms, 4-5 legs), UV.y = colour (CrowdView.Tint), UV2 = height of the joint, and 1 for the parts only the Executioner has.
// COLOR = (kind + look 0..1, gait + 2 when just hit, act + its progress or pose, yaw / TAU + 2 without the head, or + 2 * People.Mood);
// INSTANCE_CUSTOM = (old place - new place, old yaw - new yaw).
render_mode cull_back, diffuse_lambert, specular_disabled;

const int SLICES = 8;
const int STRIKE = 1;
const int DEAD = 2;
const int PANIC = 3;
const int RISE = 4;
const int AIM = 5;
const float ACT_TIME[6] = {1.0, 0.5, 0.45, 1.0, 1.1, 1.1};
const vec3 SOUL = vec3(0.2, 1.0, 0.45);

uniform bool living = false;
// what the undead remember of their weapons, see Horde.memory
uniform int memory = 0;
uniform float now;
uniform float period = 0.1333;
uniform float slice_start[SLICES];
// where the lord is and how far he can raise the dead (0 = he cannot now)
uniform vec4 raise_at = vec4(0.0);
uniform vec3 skins[4] : source_color;
uniform vec3 shirts[5] : source_color;
uniform vec3 trousers[3] : source_color;
uniform vec3 fixed_colors[24] : source_color; // from CrowdView.Tint.BONE on

varying flat vec3 paint;
varying flat vec3 shine;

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
	float look = fract(COLOR.r);
	int kind = int(COLOR.r);
	bool beheaded = !living && COLOR.a > 1.5;
	int mood = living ? int(COLOR.a * 0.5) : 0; // 1 cold, 2 frozen, 3 scared
	bool hunts = living && kind == 2;
	bool holy = living && kind == 3; // the Paladin
	bool bowman = kind == 4; // a hunter, living or not
	bool armed = !living && (((kind == 1 || kind == 2) && memory >= 1) || (kind == 0 && memory >= 2) || (bowman && memory >= 3));
	bool forked = some(look, 12.0) < 0.5; // a pitchfork or a sickle
	bool thrusts = armed && (kind == 1 || (kind == 0 && forked));
	bool axeman = living && kind == 5; // the Executioner
	bool hit = COLOR.g > 1.5;
	float gait = hit ? COLOR.g - 2.0 : COLOR.g;
	int act = int(COLOR.b);
	float elapsed = max(now - slice_start[INSTANCE_ID % SLICES], 0.0);
	float back = 1.0 - clamp(elapsed / period, 0.0, 1.0);
	float pose = act == 0 ? fract(COLOR.b) : 0.0;
	float done = act == 0 ? 0.0 : clamp(fract(COLOR.b) + elapsed / ACT_TIME[act], 0.0, 1.0);
	int bone = int(UV.x + 0.5);
	int tint = int(UV.y + 0.5);

	float beat = now * mix(6.0, 9.0, some(look, 1.0)) * (living ? 1.3 : 1.0) + look * 40.0;
	float swing = sin(beat) * gait;
	float lying = smoothstep(0.5, 1.0, pose);
	float climbing = smoothstep(0.1, 0.35, pose) * (1.0 - lying);
	float down = act == DEAD ? done * done : act == RISE ? 1.0 - smoothstep(0.15, 0.9, done) : 0.0;
	float blow = act == STRIKE ? sin(done * PI) : 0.0;
	bool bony = !living && kind == 3;
	vec3 p = VERTEX;
	if (bony && bone >= 2) { // thin arms and legs
		float middle = (bone == 2 || bone == 4 ? -1.0 : 1.0) * (bone < 4 ? 0.3 : 0.12);
		p.x = middle + (p.x - middle) * 0.5;
		p.z *= bone < 4 ? 1.0 : 0.55;
	}
	vec3 n = NORMAL;
	vec3 joint = vec3(0.0, UV2.x, 0.0);
	mat3 turn = mat3(1.0);
	vec3 shift = vec3(0.0);
	if (bone == 1) {
		if (living) {
			turn = around_y(0.5 * sin(now * 0.7 + look * 50.0) * (1.0 - gait)) * around_z(act == PANIC ? 0.25 * sin(beat * 1.7) : 0.0);
		} else {
			turn = around_z(0.25 * sin(now * 1.3 + look * 50.0) + 0.3 * (some(look, 2.0) - 0.5)) * around_x(-0.6 * lying);
			// now and then a head jumps up and turns around
			float t = fract(now * 0.07 + look * 13.0) * 16.0;
			if (t < 1.0 && lying < 0.5 && act == 0) {
				shift.y = sin(t * PI) * 0.6;
				turn = around_y(t * TAU) * turn;
			}
			if (act == DEAD) { // it rolls away
				shift = vec3((look - 0.5) * 2.0, 0.0, -0.5) * done;
				turn = around_z(done * 7.0) * turn;
			}
		}
	} else if (bone == 2 || bone == 3) {
		float side = bone == 2 ? 1.0 : -1.0;
		if (living) {
			turn = around_x(-side * swing * 0.7);
			if (mood == 3) { // hands at the mouth, trembling
				turn = around_z(side * 0.35) * around_x(-2.35 + 0.05 * sin(now * 40.0 + side));
			} else if (act == PANIC) { // both hands up, waving
				turn = around_z(side * -0.35 + 0.3 * sin(now * 17.0 + side)) * around_x(-2.7 + 0.35 * sin(now * 14.0 + side * 2.0));
			} else if ((hunts || bowman) && act == AIM) { // the left hand holds the bow, the right one pulls
				turn = side > 0.0 ? around_x(-1.5) : around_y(0.5 * done) * around_x(-1.5);
				shift.z = side > 0.0 ? 0.0 : -0.3 * smoothstep(0.1, 0.6, done);
			} else if (hunts && act == STRIKE) {
				turn = around_x(-1.6 * blow);
			} else if (holy) { // the shield in front; the hammer goes up and comes down
				turn = side > 0.0 ? around_x(-0.5 - (act == AIM ? 0.3 * done : 0.0))
					: around_x(act == AIM ? -2.7 * smoothstep(0.0, 0.5, done) : act == STRIKE ? mix(-2.7, -0.75, smoothstep(0.3, 0.55, done)) : -0.35 - swing * 0.2);
			} else if (axeman) { // the axe goes far back, then flies around with the whole body
				turn = side > 0.0 ? around_x(act == AIM ? -0.9 * done : swing * 0.3)
					: act == AIM ? around_y(-1.3 * smoothstep(0.0, 0.6, done)) * around_x(-0.45) : act == STRIKE ? around_x(-0.35) : around_x(-1.9 + swing * 0.1);
			} else if (kind == 1) { // a guard holds his spear in front of him
				turn = bone == 3 ? around_x(-0.15 * blow) : around_x(-0.7);
				shift.z = bone == 3 ? (done < 0.35 && act == STRIKE ? -0.35 * done / 0.35 : blow * 0.75) : 0.0;
			}
		} else if (armed && bowman && act == AIM) { // the bow stays still, the other hand pulls
			shift.z = side > 0.0 ? 0.0 : -0.4 * smoothstep(0.1, 0.7, done);
		} else if (thrusts && bone == 3 && climbing + lying < 0.5) {
			turn = around_x(sin(now * 2.0 + look * 30.0) * 0.08);
			shift.z = act == STRIKE ? (done < 0.35 ? -0.4 * done / 0.35 : blow * 0.6) : 0.0;
		} else {
			// stretched ahead; up while climbing; waving in the pile; up and down to strike
			turn = around_x(sin(now * 2.0 + side + look * 30.0) * 0.18 - climbing * (0.9 + 0.5 * sin(beat + side * 1.5))
				- lying * (1.0 + 0.7 * sin(now * mix(2.0, 5.0, some(look, 3.0)) + side * 2.0))
				+ (act == STRIKE ? mix(-1.5, 0.7, smoothstep(0.25, 0.6, done)) * smoothstep(0.0, 0.2, done) * (1.0 - smoothstep(0.8, 1.0, done)) : 0.0));
		}
	} else if (bone >= 4) {
		float side = bone == 4 ? 1.0 : -1.0;
		turn = around_x(side * swing * (living ? 0.8 : 0.6) + lying * side * 0.35 + climbing * side * 0.5 * sin(beat) + down * side * 0.2);
	}
	p = turn * (p - joint) + joint + shift;
	n = turn * n;
	// what this one does not have: a pot (only Zbyszek), a helmet and the like (only guards), hair, a hat, a lost hand
	bool guard = kind == 1;
	bool pot = kind == 2 && !living;
	bool hat = living && !guard && !bowman && !hunts && !holy && !axeman && some(look, 4.0) > 0.55;
	if ((tint == 14 && !pot) || (tint >= 15 && tint <= 18 && !guard && !(tint == 16 && bone == 1)) || (tint == 19 && !hat)
			|| (tint == 13 && (pot || guard || hat || bowman || hunts || holy || axeman || some(look, 4.0) < 0.15)) || (!living && !armed && bone == 3 && some(look, 5.0) < 0.12)) {
		p = joint;
	}
	if (tint == 22 ? !bony : bony && (tint == 2 || tint == 9 || tint == 13)) {
		p = joint;
	}
	if ((tint == 23 || tint == 24) && !holy) {
		p = joint;
	}
	if (((tint == 25 || (tint == 16 && bone == 1)) && !bowman) || (tint == 28 && !(armed && kind == 0 && !forked)) || (tint == 29 && !(armed && pot))
			|| ((tint == 26 || tint == 27) && !(armed && kind == 0 && forked)) || (!living && (tint == 17 || tint == 18) && !armed)) {
		p = joint;
	}
	if ((tint >= 30 || UV2.y > 0.5) && !axeman) {
		p = joint;
	}
	if ((tint == 20 && !hunts && !(living && bowman && bone == 0)) || (tint == 21 && !hunts && !(bowman && (living || armed))) || (beheaded && bone == 1)) {
		p = joint;
	}
	// the whole body: leans ahead while walking, lies in the pile, falls on its back
	mat3 body = around_z(sin(beat) * 0.08 * gait) * around_x((living ? 0.04 : 0.1) + 0.12 * gait * (living ? 1.0 : 0.0) + climbing * 0.35 + lying * 1.2 + blow * 0.22);
	body = around_y((some(look, 10.0) - 0.5) * 1.2 * down) * around_x(-1.5 * down) * body;
	p = body * (p - vec3(0.0, 0.8 * lying, 0.0));
	n = body * n;
	p.y += abs(cos(beat)) * 0.05 * gait + 0.25 * lying + 0.16 * down;
	p.z += 0.8 * down; // it falls where it stood
	p *= holy || axeman ? 1.5 : hunts ? 1.3 : mix(0.92, 1.1, some(look, 6.0));
	p.x += (mood == 3 ? 0.025 : mood == 1 ? 0.012 : 0.0) * sin(now * 42.0 + look * 20.0);
	mat3 yaw = around_y((axeman && act == STRIKE ? smoothstep(0.0, 0.85, done) * TAU : 0.0) + fract(COLOR.a) * TAU + INSTANCE_CUSTOM.w * back);
	VERTEX = yaw * p + INSTANCE_CUSTOM.xyz * back;
	NORMAL = yaw * n;

	if (bony && (tint < 6 || tint == 12)) {
		paint = fixed_colors[0] * (tint == 1 || tint == 3 ? 0.8 : 1.0) * mix(0.85, 1.05, some(look, 7.0));
	} else if (bony && tint == 11) {
		paint = fixed_colors[1];
	} else if (tint < 2) {
		paint = skins[int(some(look, 7.0) * 3.99)] * (tint == 1 ? 0.62 : 1.0);
	} else if (tint < 4) {
		paint = shirts[int(some(look, 8.0) * 4.99)] * (tint == 3 ? 0.65 : 1.0);
	} else if (tint < 6) {
		paint = trousers[int(some(look, 9.0) * 2.99)];
	} else {
		paint = fixed_colors[clamp(tint - 9, 0, 23)];
	}
	shine = vec3(0.0);
	if (bony && tint == 10 && bone == 1 && VERTEX.y > 1.42) {
		shine = SOUL * 0.9; // his eyes
	}
	if (mood == 1 || mood == 2) {
		paint = mix(paint, vec3(0.42, 0.75, 1.0), mood == 2 ? 0.8 : 0.4);
		shine = vec3(0.05, 0.12, 0.2) * (mood == 2 ? 1.5 : 0.5);
	}
	if (hit) {
		shine = vec3(0.75);
	} else if (act == RISE) {
		shine = SOUL * 0.7 * (1.0 - done);
	} else if (act == DEAD && living && !hunts && !holy && !axeman) {
		float far = distance(MODEL_MATRIX[3].xz, raise_at.xz);
		if (far < raise_at.w) {
			shine = SOUL * (0.28 + 0.2 * sin(now * 5.0));
		} else {
			paint *= 0.75;
		}
	}
}

void fragment() {
	ALBEDO = paint;
	EMISSION = shine;
	ROUGHNESS = 1.0;
}
