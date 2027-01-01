shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform sampler2D downs : source_color, filter_linear, repeat_enable;
uniform vec3 to_sun;
varying vec3 ray;
void vertex(){ray=VERTEX;VERTEX+=CAMERA_POSITION_WORLD;}
void fragment(){
    vec3 d=normalize(ray);
    float v=clamp((51.-degrees(asin(d.y)))/60.,.002,.998);
    vec3 sky=textureLod(downs,vec2(atan(d.x,-d.z)/TAU+.5,v),0.).rgb;
    sky=mix(sky,vec3(.24,.32,.44),smoothstep(.70,.92,d.y));
    float glare=max(0.,dot(d,to_sun));
    ALBEDO=sky+vec3(1.,.78,.46)*(.055*pow(glare,14.)+.11*pow(glare,85.));
}
