#version 120

#ifdef GL_ES
precision highp float;
#endif

uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferPreviousModelView;
uniform mat4 gbufferPreviousProjection;

uniform vec3 cameraPosition;
uniform vec3 previousCameraPosition;

varying vec2 texcoord;
varying vec4 reprojCol0;
varying vec4 reprojCol1;
varying vec4 reprojCol2;
varying vec4 reprojCol3;
varying vec4 prevCamOffset;

void main() {
    gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;

    // Pre-combine reprojection matrices once per vertex to halve per-pixel matrix ALU.
    mat4 prevVP = gbufferPreviousProjection * gbufferPreviousModelView;
    mat4 reproj = prevVP * gbufferModelViewInverse;
    reprojCol0 = reproj[0];
    reprojCol1 = reproj[1];
    reprojCol2 = reproj[2];
    reprojCol3 = reproj[3];

    prevCamOffset = prevVP * vec4(cameraPosition - previousCameraPosition, 0.0);
}
