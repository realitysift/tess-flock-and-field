shader_type spatial;
render_mode specular_disabled;
uniform vec3 lens;
uniform vec3 seat;
uniform bool parting;

// Leaf vertices in the authored GLB carry UV.x=.85. Wood, stakes and
// the flush bed retain UV.x=.15. Never move the physical marker or trunk.
void vertex(){
    if(parting && UV.x>.5){
        vec3 root=MODEL_MATRIX[3].xyz;
        vec2 line=seat.xz-lens.xz;
        float along=dot(root.xz-lens.xz,line)/max(dot(line,line),.01);
        float t=clamp(along,0.,1.);
        float side=distance(root.xz,lens.xz+line*t);
        float height=mix(lens.y,seat.y,t);
        vec3 scale_=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
        float hide=(1.-smoothstep(.44,1.18*scale_.x+.24,side))*
            (1.-smoothstep(.42,1.05,abs(height-root.y-1.36*scale_.y)))*
            smoothstep(-.10,.16,along)*(1.-smoothstep(.87,1.03,along));
        hide=max(hide,1.-smoothstep(.62,1.54*scale_.x,distance(root.xz,lens.xz)));
        VERTEX=mix(VERTEX,vec3(VERTEX.x*.30,.32,VERTEX.z*.30),hide);
    }
}
void fragment(){
    ALBEDO=COLOR.rgb;
    ROUGHNESS=.91;
}
