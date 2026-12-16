shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
uniform sampler2D image : source_color, filter_nearest, repeat_disable;
uniform float blink=0.;
uniform float dissolve=0.;
void fragment(){
	vec2 uv=(floor(UV*388.)+.5)/388.;
	vec4 c=texture(image,uv);
	if(c.a<.39)discard;
	if(dissolve>0. && fract(sin(dot(floor(uv*388.),vec2(34.2,89.9)))*4296.32)<dissolve)discard;
	ALBEDO=c.rgb;
	EMISSION=c.rgb*vec3(.98,.92,1.02)+blink*(.81*c.rgb+vec3(.67,.145,.043));
}
void light(){
	if(LIGHT_IS_DIRECTIONAL){
		DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*(OUTPUT_IS_SRGB?.006:.054);
	}else{
		DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*(OUTPUT_IS_SRGB?.032:.09);
	}
}
