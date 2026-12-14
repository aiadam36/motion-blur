#version 120

#define BLUR_STRENGTH 1.0 // [0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define BLUR_SAMPLES 8 // [4 6 8 12 16]
#define MAX_BLUR_RADIUS 0.05 // [0.02 0.03 0.05 0.08 0.12]
#define FRAME_TIME_SCALING
#define DITHERING
#define LINEAR_BLENDING
#define EXCLUDE_HAND

uniform sampler2D colortex0;
uniform sampler2D depthtex0;
#ifdef EXCLUDE_HAND
uniform sampler2D depthtex1;
uniform sampler2D depthtex2;
#endif

#ifdef FRAME_TIME_SCALING
uniform float frameTime;
#endif

uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferPreviousProjection;
uniform mat4 gbufferPreviousModelView;

uniform vec3 cameraPosition;
uniform vec3 previousCameraPosition;

varying vec2 texcoord;

#ifdef DITHERING
float interleavedGradientNoise(vec2 pos) {
    return fract(52.9829189 * fract(dot(pos, vec2(0.06711056, 0.00583715))));
}
#endif

#ifdef LINEAR_BLENDING
vec3 toLinear(vec3 c) {
    return pow(max(c, vec3(0.0)), vec3(2.2));
}

vec3 toSRGB(vec3 c) {
    return pow(max(c, vec3(0.0)), vec3(1.0 / 2.2));
}
#endif

vec2 getPreviousTexCoord(vec2 uv, float depth) {
    vec4 ndcPos = vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 viewPos = gbufferProjectionInverse * ndcPos;
    viewPos /= viewPos.w;

    vec4 worldPos = gbufferModelViewInverse * viewPos;

    // Sky pixels sit at depth 1.0; skip translation so the sky only blurs from rotation.
    if (depth < 1.0) {
        worldPos.xyz += cameraPosition - previousCameraPosition;
    }

    vec4 prevClip = gbufferPreviousProjection * (gbufferPreviousModelView * worldPos);
    return (prevClip.xy / prevClip.w) * 0.5 + 0.5;
}

void main() {
    vec3 baseColor = texture2D(colortex0, texcoord).rgb;

#ifdef EXCLUDE_HAND
    float depth1 = texture2D(depthtex1, texcoord).r;
    float depth2 = texture2D(depthtex2, texcoord).r;
    if (depth1 < depth2 - 0.00001) {
        gl_FragColor = vec4(baseColor, 1.0);
        return;
    }
#endif

    float depth = texture2D(depthtex0, texcoord).r;

    vec2 prevTexCoord = getPreviousTexCoord(texcoord, depth);
    vec2 velocity = (texcoord - prevTexCoord) * BLUR_STRENGTH;

#ifdef FRAME_TIME_SCALING
    // Normalize blur length relative to a 60 FPS frame (1/60s)
    float fpsScale = clamp((1.0 / 60.0) / max(frameTime, 0.0001), 0.1, 4.0);
    velocity *= fpsScale;
#endif

    float speed = length(velocity);
    if (speed < 0.0001) {
        gl_FragColor = vec4(baseColor, 1.0);
        return;
    }

    if (speed > MAX_BLUR_RADIUS) {
        velocity *= MAX_BLUR_RADIUS / speed;
    }

#ifdef DITHERING
    float jitter = interleavedGradientNoise(gl_FragCoord.xy);
#else
    float jitter = 0.5;
#endif

    vec3 accum = vec3(0.0);
    float invSamples = 1.0 / float(BLUR_SAMPLES);
    for (int i = 0; i < BLUR_SAMPLES; i++) {
        float offset = (float(i) + jitter) * invSamples - 0.5;
        vec2 sampleUV = clamp(texcoord + velocity * offset, vec2(0.0), vec2(1.0));
        vec3 sampleColor = texture2D(colortex0, sampleUV).rgb;
#ifdef LINEAR_BLENDING
        accum += toLinear(sampleColor);
#else
        accum += sampleColor;
#endif
    }

    vec3 finalColor = accum * invSamples;
#ifdef LINEAR_BLENDING
    finalColor = toSRGB(finalColor);
#endif

    gl_FragColor = vec4(finalColor, 1.0);
}
