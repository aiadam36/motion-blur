#ifdef GL_ES
precision highp float;
#endif

#ifdef USE_VANILLA_LIGHTING
uniform mat4 gbufferModelViewInverse;
#endif
#ifdef USE_FOG
uniform float fogStart;
uniform float fogEnd;
#endif

varying vec2 texcoord;
#ifdef USE_LIGHTMAP
varying vec2 lmcoord;
#endif
#ifdef USE_FOG
varying float fogDist;
varying float invFogRange;
#endif
varying vec4 glcolor;

void main() {
    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    gl_Position = gl_ProjectionMatrix * viewPos;
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
#ifdef USE_LIGHTMAP
    lmcoord = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
#endif
#ifdef USE_FOG
    fogDist = length(viewPos.xyz);
    invFogRange = 1.0 / max(fogEnd - fogStart, 0.0001);
#endif
    glcolor = gl_Color;

#ifdef USE_VANILLA_LIGHTING
    vec3 viewNormal = gl_NormalMatrix * gl_Normal;
    if (dot(viewNormal, viewNormal) > 0.00001) {
        vec3 worldNormal = normalize(mat3(gbufferModelViewInverse) * viewNormal);
        vec3 light0 = normalize(vec3(0.2, 1.0, -0.7));
        vec3 light1 = normalize(vec3(-0.2, 1.0, 0.7));
        float diffuse = max(dot(worldNormal, light0), 0.0) + max(dot(worldNormal, light1), 0.0);
        glcolor.rgb *= min(0.4 + 0.6 * diffuse, 1.0);
    }
#endif
}
