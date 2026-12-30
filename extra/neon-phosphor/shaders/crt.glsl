// Phosphor CRT: slight tube curvature, neon bloom, scanlines, vignette,
// plus a slow pulsing halo around whatever is selected.
// Needs custom-shader-animation = true for the pulse (the rest is static).

const float CURVATURE = 0.03;  // 0.0 = flat glass
const float BLOOM     = 0.35;  // neon glow strength
const float SCANLINE  = 0.14;  // 0.0 = no scanlines
const float VIGNETTE  = 0.9;

// ── Selection halo ──────────────────────────────────────────────
// The shader finds selected things by colour, so these two colours must be
// used for nothing else. They sit a few steps off the palette colours they
// stand in for, so they look the same:
//   SEL_KEY  #0c3a1a — mouse selection (selection-background in config.ghostty,
//                      selectionBg in the Claude Code theme). The shader swaps
//                      it for the see-through window background, so its own look
//                      doesn't matter; it is dark green
//                      so the edges of the selected text blend cleanly.
//   OPT_KEY  #00eef8 — highlighted menu option (suggestion in the Claude Code
//                      theme, or any app's highlight colour); stands in for #00f0ff
const vec3  SEL_KEY    = vec3(12.0, 58.0, 26.0) / 255.0;
const vec3  SEL_GLOW   = vec3(76.0, 230.0, 76.0) / 255.0;  // green halo (palette 2)
// Must equal background-opacity in config.ghostty, so the selection is as
// see-through as the rest of the window.
const float BG_ALPHA   = 0.85;
const vec3  OPT_KEY    = vec3(0.0, 238.0, 248.0) / 255.0;
const float KEY_TOL    = 0.015; // colour match tolerance (keys are ~0.03 from palette)
const float PERIOD     = 2.6;   // seconds per pulse
const float HALO       = 0.85;  // outside glow strength at the top of the pulse
const float HALO_RADIUS = 7.0;  // px
const float INNER_LIFT = 0.45;  // inside brightens toward white as the halo fades
const float INNER_DIM  = 0.25;  // inside dims as the halo swells

vec3 toLinear(vec3 c) { return pow(c, vec3(2.2)); }

// 1.0 if c is key (in either sRGB or linear encoding), 0.0 otherwise.
float keyMatch(vec3 c, vec3 key) {
    float d = min(distance(c, key), distance(c, toLinear(key)));
    return 1.0 - smoothstep(KEY_TOL * 0.5, KEY_TOL, d);
}

vec3 unpremul(vec4 t) { return t.a > 0.001 ? t.rgb / t.a : t.rgb; }

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;

    // Barrel distortion
    vec2 cc = uv - 0.5;
    float dist = dot(cc, cc);
    uv += cc * dist * CURVATURE;
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
        fragColor = vec4(0.0);  // transparent outside the curved glass
        return;
    }

    // Ghostty passes premultiplied alpha; keep it so background-opacity works.
    vec4 base = texture(iChannel0, uv);
    vec3 col = base.rgb;
    float alpha = base.a;  // glow brightens colour only; never adds opacity

    // Bloom: cheap 5x5 box blur added back on top
    vec2 px = 1.5 / iResolution.xy;
    vec4 glow = vec4(0.0);
    for (int x = -2; x <= 2; x++) {
        for (int y = -2; y <= 2; y++) {
            glow += texture(iChannel0, uv + vec2(x, y) * px);
        }
    }
    col += (glow.rgb / 25.0) * BLOOM;

    // ── Selection halo ──────────────────────────────────────────
    // Exact texel reads, so filtering never blurs a key colour.
    ivec2 size = ivec2(iResolution.xy);
    ivec2 here = clamp(ivec2(uv * iResolution.xy), ivec2(0), size - 1);
    vec3 me = unpremul(texelFetch(iChannel0, here, 0));
    float inSel = keyMatch(me, SEL_KEY);
    float inOpt = keyMatch(me, OPT_KEY);
    float inside = max(inSel, inOpt);

    // Soft pulse: 0 → 1 → 0. Inside and outside move in opposite phase.
    float p = 0.5 + 0.5 * sin(iTime * 6.28318 / PERIOD);

    if (inSel > 0.0) {
        // Selection: the plain see-through background inside, against the
        // pulsing green outside. Match the encoding the key was found in.
        bool lin = distance(me, toLinear(SEL_KEY)) < distance(me, SEL_KEY);
        vec3 bg = lin ? toLinear(iBackgroundColor) : iBackgroundColor;
        col = mix(col, bg * BG_ALPHA, inSel);  // premultiplied
        alpha = mix(alpha, BG_ALPHA, inSel);
    }
    if (inOpt > 0.0) {
        // Inside: brighter when the halo is low, dimmer when it is high.
        vec3 lifted = mix(col, vec3(1.0), INNER_LIFT * (1.0 - p));
        col = mix(col, lifted * (1.0 - INNER_DIM * p), inOpt);
    }

    // Outside: ring of taps around the pixel; nearer key pixels glow more.
    float sel = 0.0, opt = 0.0, wsum = 0.0;
    for (int ring = 1; ring <= 3; ring++) {
        float r = HALO_RADIUS * float(ring) / 3.0;
        float w = 1.0 - float(ring - 1) / 3.0;
        for (int i = 0; i < 8; i++) {
            float a = float(i) * 0.785398 + float(ring) * 0.39;
            ivec2 q = clamp(here + ivec2(round(vec2(cos(a), sin(a)) * r)),
                            ivec2(0), size - 1);
            vec3 c = unpremul(texelFetch(iChannel0, q, 0));
            sel += keyMatch(c, SEL_KEY) * w;
            opt += keyMatch(c, OPT_KEY) * w;
            wsum += w;
        }
    }
    sel = clamp(sel / wsum * 2.5, 0.0, 1.0);
    opt = clamp(opt / wsum * 2.5, 0.0, 1.0);
    vec3 halo = SEL_GLOW * sel + OPT_KEY * opt;
    col += halo * HALO * p * (1.0 - inside) * alpha;

    // Scanlines (2px period)
    col *= (1.0 - SCANLINE) + SCANLINE * sin(fragCoord.y * 3.14159);

    // Vignette
    col *= 1.0 - dist * VIGNETTE;

    fragColor = vec4(col, alpha);
}
