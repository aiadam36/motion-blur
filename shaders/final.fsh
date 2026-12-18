#version 120

#ifdef GL_ES
precision highp float;
#endif

#define BLUR_STRENGTH 1.0 // [0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define BLUR_SAMPLES 6 // [4 6 8 12 16]
#define MAX_BLUR_RADIUS 0.05 // [0.02 0.03 0.05 0.08 0.12]
#define FRAME_TIME_SCALING
#define DITHERING
#define LINEAR_BLENDING
#define EXCLUDE_HAND

uniform sampler2D colortex0;
uniform sampler2D depthtex0;
#ifdef EXCLUDE_HAND
uniform sampler2D colortex1;
#endif
// colortex1 defaults to clearing to vec4(1.0) in Iris/OptiFine; clear to 0 so only hand pixels match.
const vec4 colortex1ClearColor = vec4(0.0, 0.0, 0.0, 0.0);

#ifdef FRAME_TIME_SCALING
uniform float frameTime;
#endif

uniform mat4 gbufferProjectionInverse;

varying vec2 texcoord;
varying vec4 reprojCol0;
varying vec4 reprojCol1;
varying vec4 reprojCol2;
varying vec4 reprojCol3;
varying vec4 prevCamOffset;

#ifdef DITHERING
float interleavedGradientNoise(vec2 pos) {
    return fract(52.9829189 * fract(dot(pos, vec2(0.06711056, 0.00583715))));
}
#endif

#ifdef LINEAR_BLENDING
// Gamma 2.0 approximation avoids pow(0.0, y) NaN issues on Adreno/mobile GPUs.
vec3 toLinear(vec3 c) {
    return c * c;
}

vec3 toSRGB(vec3 c) {
    return sqrt(max(c, vec3(0.0)));
}
#endif

vec2 getPreviousTexCoord(vec2 uv, float depth) {
    vec4 ndcPos = vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 viewPos = gbufferProjectionInverse * ndcPos;
    if (abs(viewPos.w) < 0.00001) {
        return uv;
    }
    viewPos /= viewPos.w;

    mat4 reproj = mat4(reprojCol0, reprojCol1, reprojCol2, reprojCol3);
    vec4 prevClip = reproj * viewPos;

    // Sky pixels sit at depth 1.0; skip translation so the sky only blurs from rotation.
    if (depth < 1.0) {
        prevClip += prevCamOffset;
    }

    if (abs(prevClip.w) < 0.00001) {
        return uv;
    }
    return (prevClip.xy / prevClip.w) * 0.5 + 0.5;
}

void main() {
    vec3 baseColor = texture2D(colortex0, texcoord).rgb;
    vec3 finalColor = baseColor;

    bool isHand = false;
#ifdef EXCLUDE_HAND
    isHand = texture2D(colortex1, texcoord).r > 0.5;
#endif

    if (!isHand) {
        float depth = texture2D(depthtex0, texcoord).r;
        vec2 prevTexCoord = getPreviousTexCoord(texcoord, depth);
        vec2 velocity = (texcoord - prevTexCoord) * BLUR_STRENGTH;

#ifdef FRAME_TIME_SCALING
        // Normalize blur length relative to a 60 FPS frame (1/60s)
        float fpsScale = clamp((1.0 / 60.0) / max(frameTime, 0.0001), 0.1, 4.0);
        velocity *= fpsScale;
#endif

        float speed = length(velocity);
        if (speed >= 0.0003) {
            if (speed > MAX_BLUR_RADIUS) {
                velocity *= MAX_BLUR_RADIUS / speed;
            }

#ifdef DITHERING
            float jitter = interleavedGradientNoise(gl_FragCoord.xy);
#else
            float jitter = 0.5;
#endif

            float invSamples = 1.0 / float(BLUR_SAMPLES);
            vec2 stepUV = velocity * invSamples;
            vec2 sampleUV = texcoord + velocity * (jitter * invSamples - 0.5);

            vec3 accum = vec3(0.0);
            for (int i = 0; i < BLUR_SAMPLES; i++) {
                vec3 sampleColor = texture2D(colortex0, clamp(sampleUV, vec2(0.0), vec2(1.0))).rgb;
#ifdef LINEAR_BLENDING
                accum += toLinear(sampleColor);
#else
                accum += sampleColor;
#endif
                sampleUV += stepUV;
            }

            finalColor = accum * invSamples;
#ifdef LINEAR_BLENDING
            finalColor = toSRGB(finalColor);
#endif
        }
    }

    gl_FragColor = vec4(finalColor, 1.0);
}
