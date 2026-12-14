#ifdef GL_ES
precision highp float;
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
    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    gl_Position = gl_ProjectionMatrix * viewPos;
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
#ifdef USE_LIGHTMAP
    lmcoord = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
#endif
#ifdef USE_FOG
    fogDist = length(viewPos.xyz);
#endif
    glcolor = gl_Color;
}
