// Our OS starfield: stars fly slowly outward from the centre, behind the text.
// Stars are added only on dark pixels (by brightness), so text and the prompt stay clean.

const int   LAYERS  = 3;
const float DENSITY = 22.0;   // star cells across the screen height
const float SPEED   = 0.035;  // how fast you fly forward
const float GLOW    = 0.75;   // overall star strength
const vec3  TINT    = vec3(0.86, 0.95, 1.0);   // cool white with a hint of our teal

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float star(vec2 cell, vec2 f, float layer, float t) {
    vec2 seed = cell + layer * vec2(19.1, 7.3);
    if (hash(seed + 9.0) < 0.35) return 0.0;               // leave some cells empty
    vec2 pos = 0.2 + 0.6 * vec2(hash(seed), hash(seed + 0.7));
    float size = 0.05 * (0.4 + 0.6 * hash(seed + 2.0));
    float twinkle = 0.75 + 0.25 * sin(t * (0.4 + hash(seed + 5.0)) + 6.28 * hash(seed + 6.0));
    float d = length(f - pos);
    return (0.5 + 0.5 * hash(seed + 3.0)) * twinkle * (1.0 - smoothstep(size * 0.15, size * 0.55, d));
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    vec2 c = (uv - 0.5) * vec2(iResolution.x / iResolution.y, 1.0);   // centred, square units
    float t = iTime;

    float b = 0.0;
    for (int i = 0; i < LAYERS; i++) {
        float fi = float(i);
        float zoom = 1.0 + mod(t * SPEED * (0.5 + 0.45 * fi) + fi * 0.33, 1.0);   // loops seamlessly enough at this speed
        vec2 g = c / zoom * DENSITY * (1.0 + 0.45 * fi);
        float edge = 1.0 - smoothstep(0.35, 0.85, length(c));   // fade toward the corners
        b += star(floor(g), fract(g), fi, t) * (1.0 - 0.25 * fi) * edge;
    }

    vec4 term = texture(iChannel0, uv);
    float luma = dot(term.rgb, vec3(0.299, 0.587, 0.114));
    float dark = smoothstep(0.55, 0.8, 1.0 - luma);         // 1 on dark background, 0 on text
    fragColor = vec4(term.rgb + TINT * b * GLOW * dark, term.a);
}
