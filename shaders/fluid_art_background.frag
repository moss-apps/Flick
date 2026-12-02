#version 460 core
#include <flutter/runtime_effect.glsl>

// Blurred-artwork variant of the fluid background.
//
// The palette keeps the effect tied to the album colour mode; the two art
// samplers crossfade between consecutive covers.
//
// Uniform slots:
//   0-1   uSize (physical pixels)
//   2     uTime (seconds)
//   3-5   uColorA
//   6-8   uColorB
//   9     uIntensity
//   10    uRibs
//   11    uArtMix
uniform vec2 uSize;
uniform float uTime;
uniform vec3 uColorA;
uniform vec3 uColorB;
uniform float uIntensity;
uniform float uRibs;
uniform float uArtMix;

// Sampler 0: outgoing cover. Sampler 1: incoming cover.
uniform sampler2D uArtA;
uniform sampler2D uArtB;

out vec4 fragColor;

const float TAU = 6.28318530718;

float hash21(vec2 p) {
    p = fract(p * vec2(37.17, 91.73));
    p += dot(p, p + 19.19);
    return fract((p.x + p.y) * p.x);
}

float valueNoise(vec2 p) {
    vec2 cell = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);

    float a = hash21(cell);
    float b = hash21(cell + vec2(1.0, 0.0));
    float c = hash21(cell + vec2(0.0, 1.0));
    float d = hash21(cell + vec2(1.0, 1.0));

    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Three octaves is enough for a soft background and stays cheap on mobile.
float fbm(vec2 p) {
    float total = 0.0;
    float amp = 0.55;
    mat2 turn = mat2(0.83, 0.56, -0.56, 0.83);

    for (int i = 0; i < 3; i++) {
        total += amp * valueNoise(p);
        p = turn * p * 2.11 + vec2(11.3, 5.7);
        amp *= 0.48;
    }

    return total;
}

void main() {
    vec2 size = max(uSize, vec2(1.0));
    vec2 uv = FlutterFragCoord().xy / size;
    vec2 p = uv - 0.5;
    p.x *= size.x / size.y;

    float t = uTime * 0.042;

    // First warp: broad, slow eddies.
    vec2 q = vec2(
        fbm(p * 1.15 + vec2(t * 0.55, -t * 0.31)),
        fbm(p * 1.15 + vec2(4.7, 8.3) + vec2(-t * 0.38, t * 0.44))
    );

    // Second warp: fold the first field back through itself for the liquid,
    // layered look.
    vec2 r = vec2(
        fbm(p * 1.85 + (q - 0.5) * 1.9 + vec2(t * 0.27, 1.9)),
        fbm(p * 1.85 + (q - 0.5) * 1.6 + vec2(7.1, -t * 0.22))
    );

    vec2 drift = (q - 0.5) * 0.16 + (r - 0.5) * 0.075;

    // Fluted-glass x remap: vertical bands nudge the sample sideways. The
    // warp wobbles the phase so the ribs never look mechanical.
    float flute = sin(uv.x * 16.0 * TAU + q.y * 2.0 + t * 0.4);
    vec2 artUv = uv + drift;
    artUv.x += uRibs * flute * 0.008;
    artUv.y += uRibs * 0.0025 * sin(uv.y * 9.0 * TAU + p.x * 2.0);

    // Zoom in slightly so the warped sample never reaches a clamped edge.
    artUv = (artUv - 0.5) * 0.9 + 0.5;
    artUv = clamp(artUv, vec2(0.002), vec2(0.998));

    vec3 artA = texture(uArtA, artUv).rgb;
    vec3 artB = texture(uArtB, artUv).rgb;
    vec3 art = mix(artA, artB, clamp(uArtMix, 0.0, 1.0));

    // Pull the blurred cover down into a dark, low-contrast range.
    art = pow(max(art, vec3(0.0)), vec3(1.22));
    float luma = dot(art, vec3(0.2126, 0.7152, 0.0722));

    vec3 palette = mix(
        uColorA,
        uColorB,
        clamp(0.2 + uIntensity * 0.55, 0.0, 1.0)
    );
    vec3 tinted = art * (palette * 2.1 + 0.16);
    vec3 color = mix(uColorA, tinted, 0.7);
    color += art * luma * 0.1;

    // Palette light catches the ribs; the dark side of each flute is damped.
    float ribs = clamp(uRibs, 0.0, 1.0);
    float ridge = pow(max(flute, 0.0), 5.0);
    color += palette * ridge * ribs * (0.035 + uIntensity * 0.045);
    color *= 1.0 - ribs * (0.035 + 0.025 * (0.5 + 0.5 * flute));

    float energy = clamp(uIntensity, 0.0, 1.2);
    color *= mix(0.78, 1.0, energy);

    // Soft vignette.
    vec2 vp = (uv - 0.5) * vec2(1.05, 0.92);
    float vignette = 1.0 - smoothstep(0.26, 0.86, length(vp));
    color *= mix(0.52, 1.0, vignette);

    color = clamp(color, 0.0, 1.0);

    // Dithering hides banding in the very dark parts of the gradient.
    float dither = hash21(FlutterFragCoord().xy * 0.75) - 0.5;
    color += dither / 255.0;

    fragColor = vec4(color, 1.0);
}
