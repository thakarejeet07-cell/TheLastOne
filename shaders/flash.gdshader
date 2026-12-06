shader_type canvas_item;

// 0.0 = normal picture, 1.0 = completely white. The zombie script flashes this on a hit.
uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 colour = texture(TEXTURE, UV) * COLOR;
	colour.rgb = mix(colour.rgb, vec3(1.0), flash * colour.a);
	COLOR = colour;
}
