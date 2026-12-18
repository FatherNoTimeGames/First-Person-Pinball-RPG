shader_type spatial;
render_mode unshaded, cull_front;

uniform vec3 room_size = vec3(26.0,18.0,42.0);
varying vec3 p;
varying vec3 n;

void vertex(){
	p = VERTEX;
	n = abs(NORMAL);
}

// Soft, screen-filtered paint and metal seams on a single box interior.
float stripe(float d, float half_width){
	float aa = max(0.001, fwidth(d) * 0.55);
	return 1.0 - smoothstep(half_width - aa, half_width + aa, abs(d));
}

float repeat_dist(float x, float period){
	return abs(mod(x + period * 0.5, period) - period * 0.5);
}

void fragment(){
	vec3 h = room_size * 0.5;
	float x = abs(p.x);
	float height = p.y + h.y;
	float y = abs(height - 1.9);
	float along = h.z - p.z;
	float bay = repeat_dist(along, 6.0);
	float deck = h.y - abs(p.y);
	float side = h.x - x;
	float end = h.z - abs(p.z);
	vec3 ice = vec3(0.32,0.88,0.96);
	vec3 sun = vec3(1.0,0.65,0.25);
	vec3 lamp = vec3(0.88,0.97,1.0);
	vec3 paint = p.x < 0.0 ? ice : sun;
	vec3 dark = vec3(0.075,0.105,0.14);
	vec3 grey = vec3(0.42,0.465,0.51);
	vec3 c;
	vec2 tile;
	float border;
	float light = 0.0;
	if(n.z > 0.5){
		tile = vec2(p.x, p.y);
		border = min(deck, side);
		float band = abs(x - room_size.x*0.245);
		c = grey * (0.76 + 0.17*cos(p.x*0.55));
		c = mix(c, dark, stripe(height-5.2, 0.67));
		c = mix(c, lamp, stripe(height-5.2,0.025)*step(3.0,x));
		c = mix(c, dark, stripe(x,0.20));
		c = mix(c, lamp, stripe(x,0.028)*step(0.8,abs(height-5.2)));
		// Two floor-level lanes on each end wall. The markings do not affect aim.
		float lane = stripe(band, room_size.x*0.132);
		float target = stripe(height-2.25,2.12);
		c = mix(c, paint * 0.88, lane * target);
		c = mix(c, paint, stripe(band-room_size.x*0.148,0.055)*target);
		float chevron = stripe(repeat_dist(x+0.68*abs(height-1.35),1.15),0.24);
		c = mix(c,dark,chevron*lane*stripe(height-1.35,0.74)*0.48);
		c = mix(c, dark, stripe(side-0.43,0.43));
		light = stripe(side-0.44,0.105)*step(0.8,deck);
	} else if(n.x > 0.5){
		tile = vec2(along,p.y);
		border = min(end,deck);
		c = grey*(0.86+0.20*cos((bay-3.0)*0.94)+0.12*cos(y*0.95));
		c += lamp*0.23*exp(-abs(deck-1.6)*1.5);
		c = mix(c,dark, stripe(y,1.2)*0.84);
		c = mix(c,paint*0.85,stripe(y-1.19,0.047));
		c = mix(c,dark,stripe(bay,0.39));
		c = mix(c,grey*1.26,stripe(bay-0.43,0.027));
		c = mix(c,dark,stripe(deck-0.62,0.62));
		light = stripe(bay,0.085)*step(1.7,y)*step(1.48,deck);
		light += stripe(deck-0.64,0.105)*step(0.51,bay);
		c += paint*stripe(y-1.48,0.13)*stripe(bay-2.52,0.26)*0.52;
	} else {
		tile = vec2(p.x,along);
		border = min(end,side);
		float rail = abs(x - h.x * 0.61);
		c = grey*(p.y > 0.0 ? 0.88 : 0.56);
		c += 0.14*lamp*exp(-rail);
		c = mix(c,dark,stripe(rail,0.62)*0.95);
		c = mix(c,grey*1.25,stripe(rail-0.72,0.035));
		c = mix(c,grey*1.62,stripe(x-h.x*0.32,0.054));
		c = mix(c,paint,stripe(bay,0.075)*stripe(x-h.x*0.32,0.41));
		if (p.y < 0.0){
			c = mix(c,paint,stripe(x-room_size.x*0.245,0.056)*step(0.5,bay));
			c = mix(c,paint,0.65*stripe(x-room_size.x*0.245,room_size.x*0.132)*stripe(end-0.32,0.16));
		}
		c = mix(c,lamp*0.8,stripe(x,0.045)*step(1.0,bay));
		c = mix(c,dark,stripe(side,0.63));
		light = stripe(rail, p.y > 0.0 ? 0.24 : 0.10)*step(0.32,bay);
		light += stripe(side-0.67,0.045);
	}
	vec2 cell = floor(tile/3.0);
	float variation = fract(sin(dot(cell,vec2(17.67,57.31)))*1568.12);
	c *= 0.96 + 0.07*variation;
	float seam = min(repeat_dist(tile.x,3.0),repeat_dist(tile.y,3.0));
	c *= 1.0 - 0.41*stripe(seam,0.014);
	c *= 1.0 - 0.48*exp(-max(0.0,border)*1.75);
	c = mix(c,lamp,clamp(light,0.0,1.0));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(max(c,vec3(0.0)),vec3(2.2));
}
