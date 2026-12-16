shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec3 pigment = vec3(1.);
uniform int style;
uniform float wind;
varying vec3 p;

void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float sway=wind*sin(1.92*TIME+1.03*p.x-0.77*p.z)*(.29+.71*fract(3.*UV.y));
	VERTEX.x+=sway;
	VERTEX.z+=sway*.34;
}
void fragment(){
	vec4 c=texture(atlas,UV);
	if(c.a<.4)discard;
	vec3 al=c.rgb*pigment;
	if(style==2){
		float r=sin(-16.*p.z+2.*sin(3.*p.x+TIME)+TIME)+sin(-24.*p.z-3.*sin(5.*p.x-TIME));
		al=vec3(.008,.079,.192)+vec3(.11,.26,.39)*smoothstep(1.36,2.,r);
		al+=vec3(.025,.071,.098)*smoothstep(.22,1.63,abs(p.z+5.1));
	}
	if(style==4){
		float grain=sin(p.x*2.51+p.z*.73)*cos(p.z*3.7+p.x*1.28)+.23*sin(p.x*17.+p.z*13.);
		float path=abs(p.x+3.*tanh(p.z*.31)+.31*p.z+.31);
		float clay=(1.-smoothstep(1.2,1.88,path+grain*.24))*(1.-smoothstep(3.,4.,-p.z));
		al=mix(al,al.rrr*vec3(2.3,1.35,1.),clay*.67);
	}
	vec3 fill=vec3(.235,.30,.57);
	if(style==1)fill=vec3(.45,.58,.99);
	if(style==3)fill=vec3(.82,1.16,1.86);
	if(style==5)fill=vec3(.65,.55,.38);
	if(OUTPUT_IS_SRGB) {
		fill=sqrt(fill);
		al=c.rgb*sqrt(pigment);
		if(style==2)al=vec3(.08,.34,.52)+.32*smoothstep(1.47,1.98,sin(p.z*23.+TIME)+sin(4.*p.x+p.z*14.+TIME));
	}
	ALBEDO=al;
	EMISSION=al*fill;
}
void light(){
	if(LIGHT_IS_DIRECTIONAL){
		float ndl=abs(dot(NORMAL,LIGHT));
		float power=style==1||style==3?.75:mix(.09,1.,ndl);
		DIFFUSE_LIGHT+=power*ATTENUATION*LIGHT_COLOR*(OUTPUT_IS_SRGB?.126:.31);
	} else {
		DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR*(OUTPUT_IS_SRGB?.084:.235);
	}
}
