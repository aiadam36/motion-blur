#ifdef GL_ES
precision highp float;
#endif

#ifdef USE_TEXTURE
uniform sampler2D texture;
#endif
#ifdef USE_LIGHTMAP
uniform sampler2D lightmap;
#endif
#ifdef USE_ENTITY_COLOR
uniform vec4 entityColor;
#endif
#ifdef USE_ALPHA_TEST
uniform float alphaTestRef;
#endif

varying vec2 texcoord;
#ifdef USE_LIGHTMAP
varying vec2 lmcoord;
#endif
varying vec4 glcolor;

void main() {
    vec4 color = glcolor;
#ifdef USE_TEXTURE
    color *= texture2D(texture, texcoord);
#endif
#ifdef USE_LIGHTMAP
    color *= texture2D(lightmap, lmcoord);
#endif
#ifdef USE_ENTITY_COLOR
    color.rgb = mix(color.rgb, entityColor.rgb, entityColor.a);
#endif
#ifdef USE_ALPHA_TEST
    if (color.a < alphaTestRef) discard;
#endif

    gl_FragData[0] = color;
#ifdef IS_HAND
    gl_FragData[1] = vec4(1.0, 0.0, 0.0, 1.0);
#endif
}
