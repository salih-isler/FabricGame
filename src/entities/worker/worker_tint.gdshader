shader_type canvas_item;
// Çalışan karesini kişinin renkleriyle boyar. Maske: kırmızı gömlek, yeşil saç, mavi ten.
uniform sampler2D mask : filter_linear_mipmap;
uniform vec4 shirt : source_color = vec4(1.0);
uniform vec4 hair : source_color = vec4(1.0);
uniform vec4 skin : source_color = vec4(1.0);

void fragment() {
	vec4 part = texture(mask, UV);
	vec3 tint = mix(vec3(1.0), shirt.rgb, part.r);
	tint = mix(tint, hair.rgb, part.g);
	tint = mix(tint, skin.rgb, part.b);
	COLOR.rgb *= tint;
}
