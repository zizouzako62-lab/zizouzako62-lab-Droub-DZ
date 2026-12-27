shader_type sky;
uniform float day = 0.82;
uniform float clouds = 0.0;
uniform vec3 sun = vec3(0.3,0.12,-0.94);
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.543);}
float noise(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
void sky(){
	vec3 d=EYEDIR;
	float h=max(0.,d.y);
	float dusk=1.-smoothstep(0.12,0.55,sun.y);
	float glow=max(0.,dot(d,sun));
	vec3 horizon=mix(vec3(.77,.88,.94),vec3(1.,.53,.32),dusk);
	vec3 col=mix(horizon,vec3(.135,.39,.64),smoothstep(0.,.65,pow(h,.72)));
	col=mix(vec3(.03,.055,.125),col,day);
	vec2 uv=d.xz/(h+.045)*vec2(.75,2.);
	float f=noise(uv)*.53+noise(uv*2.2)*.27+noise(uv*4.7)*.14+noise(uv*9.)*.06;
	col=mix(col,mix(vec3(1.,.86,.72),vec3(.48,.51,.57),clouds)*(.16+day*.84),smoothstep(.45-clouds*.4,.77,f)*smoothstep(0.,.09,h));
	col+=vec3(1.,.65,.26)*(pow(glow,17.)*.46+pow(glow,260.)*.43+smoothstep(.9995,.9996,glow)*2.)*(1.-clouds);
	COLOR=col;
}
