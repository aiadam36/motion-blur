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
#ifdef USE_FOG
uniform vec3 fogColor;
uniform float fogStart;
uniform float fogEnd;
uniform float fogDensity;
uniform int fogMode;
#endif

varying vec2 texcoord;
#ifdef USE_LIGHTMAP
varying vec2 lmcoord;
#endif
#ifdef USE_FOG
varying float fogDist;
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

#ifdef USE_FOG
    float fogFactor = 0.0;
    if (fogMode == 2048) { // GL_EXP
        fogFactor = 1.0 - clamp(exp(-fogDensity * fogDist), 0.0, 1.0);
    } else if (fogMode == 2049) { // GL_EXP2
        float d = fogDensity * fogDist;
        fogFactor = 1.0 - clamp(exp(-(d * d)), 0.0, 1.0);
    } else { // GL_LINEAR (9729)
        fogFactor = clamp((fogDist - fogStart) / max(fogEnd - fogStart, 0.0001), 0.0, 1.0);
    }
    color.rgb = mix(color.rgb, fogColor, fogFactor);
#endif

    gl_FragData[0] = color;
#ifdef IS_HAND
    gl_FragData[1] = vec4(1.0, 0.0, 0.0, 1.0);
#endif
}
