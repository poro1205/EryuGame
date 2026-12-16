shader_type canvas_item;
render_mode unshaded;
uniform sampler2D view : hint_screen_texture, repeat_disable, filter_linear_mipmap;
void fragment(){
	vec2 q=SCREEN_UV;
	vec3 c=textureLod(view,q,0.).rgb;
	float f=smoothstep(.32,.535,abs(q.y-.49));
	c=mix(c,textureLod(view,q,1.89).rgb,.79*f);
	c+=.42*max(textureLod(view,q,3.6).rgb-.66,vec3(0));
	c+=.37*max(textureLod(view,q,5.).rgb-.60,vec3(0));
	c=min(c,vec3(.87))+.13*(1.-exp(-max(vec3(0),c-.87)*6.3));
	c=clamp((c-.28)*1.065+.29,0.,1.)*(1.-.61*dot(q-.5,q-.5));
	COLOR=vec4(c,1.);
}
