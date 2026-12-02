#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;       // 0, 1 - physical pixels
uniform float uTime;      // 2
uniform vec3 uColorA;     // 3, 4, 5
uniform vec3 uColorB;     // 6, 7, 8
uniform vec3 uColorC;     // 9, 10, 11
uniform float uIntensity; // 12
uniform float uRibs;      // 13

out vec4 fragColor;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 345.45));
    p += dot(p, p + 34.345);
    return fract(p.x * p.y);
}

float valueNoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);

    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));

    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
    float value = 0.0;
    float amplitude = 0.5;
    mat2 rotation = mat2(0.8, 0.6, -0.6, 0.8);

    for (int i = 0; i < 3; i++) {
        value += amplitude * valueNoise(p);
        p = rotation * p * 2.03 + 13.7;
        amplitude *= 0.5;
    }

    return value;
}

void main() {
    vec2 size = max(uSize, vec2(1.0));
    vec2 uv = FlutterFragCoord().xy / size;
    vec2 p = uv - 0.5;
    p.x *= size.x / size.y;

    float t = uTime * 0.045;

    float n1 = fbm(p * 1.25 + vec2(t, -t * 0.7));
    float n2 = fbm(
        p * 1.9 +
        vec2(n1 * 1.6, -n1 * 1.2) +
        vec2(-t * 0.6, t * 0.45)
    );

    float field = smoothstep(0.18, 0.92, n2);
    float halo = smoothstep(
        0.35,
        1.0,
        length(p + vec2(n1 - 0.5, n2 - 0.5) * 0.9)
    );

    vec3 color = uColorA;
    color = mix(color, uColorB, field * uIntensity);
    color = mix(color, uColorC, halo * uIntensity * 0.4);

    // Reserved for the fluted-glass variant. v1 keeps this at zero.
    float rib = 0.5 + 0.5 * sin((uv.x + n1 * 0.015) * 140.0);
    color *= 1.0 - uRibs * 0.05 * rib;

    float vignette = 1.0 - smoothstep(
        0.15,
        1.05,
        length(p * vec2(0.9, 0.7))
    );
    color *= mix(0.48, 1.0, vignette);

    // A tiny amount of dither keeps the slow, dark gradient from banding.
    float dither = hash21(FlutterFragCoord().xy) - 0.5;
    color += dither / 255.0;

    fragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
