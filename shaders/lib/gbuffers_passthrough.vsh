#ifdef GL_ES
precision highp float;
#endif

varying vec2 texcoord;
#ifdef USE_LIGHTMAP
varying vec2 lmcoord;
#endif
varying vec4 glcolor;

void main() {
    gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
#ifdef USE_LIGHTMAP
    lmcoord = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
#endif
    glcolor = gl_Color;
}
