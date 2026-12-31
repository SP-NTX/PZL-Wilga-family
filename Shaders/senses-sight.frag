#version 120
uniform vec4 fg_Viewport;
uniform float tunnel;
uniform float black;
uniform float red;

void main()
{
    vec2 h = 0.5 * fg_Viewport.zw;
    float d = length(gl_FragCoord.xy - fg_Viewport.xy - h) / length(h);
    float edge = mix(1.7, 0.15, tunnel);
    float keep = 1.0 - smoothstep(0.35 * edge, edge, d);
    keep = mix(1.0, keep, smoothstep(0.0, 0.1, tunnel)) * (1.0 - 0.3 * tunnel) * (1.0 - black);
    vec3 tint = mix(vec3(1.0), vec3(0.75, 0.35, 0.33), red) * (1.0 - 0.5 * red * smoothstep(0.3, 1.0, d));
    gl_FragColor = vec4(clamp(keep * tint, 0.0, 1.0), 1.0);
}
