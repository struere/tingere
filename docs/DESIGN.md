# Tingere Design & Performance Findings

Tingere is a standalone, zero-dependency Roblox/Luau color science library
(`src/init.luau`) built for [Struere](https://github.com/struere).

It targets three design goals simultaneously: exact colorimetric fidelity
(IEC 61966-2-1 sRGB, Bjorn Ottosson's OKLab/OKLCH, WCAG 2.1), zero surprise
artifacts on edge cases (gamut boundaries, achromatic grays, float32 `Color3`
quantization, extreme palette accents), and low-overhead `--!native` Luau
execution.

## Architecture & Key Techniques

### 1. Zero-Allocation Byte Hex Parser
`fromHex` and `tryFromHex` avoid `string.match`, `string.sub`, and `tonumber`
entirely. They inspect ASCII bytes directly via `string.byte` and map each
nibble through branch-predicted range arithmetic (`'0'..'9'`, `'A'..'F'`,
`'a'..'f'`), expanding 3-digit shorthand `x` via `(x * 17) / 255` so `#RGB` and
`#RRGGBB` produce identical `Color3` values with zero intermediate string
allocations.

### 2. Exact IEC 61966-2-1 & Bjorn Ottosson OKLab/OKLCH
- `toLinear` and `fromLinear` use the standard `0.04045` / `0.0031308`
  piecewise sRGB transfer function (matching both IEC 61966-2-1 and the WCAG
  2.1 relative luminance specification).
- `toOKLab` / `fromOKLab` use Bjorn Ottosson's exact linear-sRGB <-> LMS <->
  OKLab matrices.
- `toOKLCH` applies an achromatic epsilon (`C < 1e-6`) to suppress the
  `~3.7e-8` matrix-rounding residue on neutral grays and white, returning clean
  `C = 0, H = 0`.
- `mixOKLCH` checks both endpoints against the same achromatic threshold so
  mixing black/white/gray with a chromatic color preserves the chromatic hue
  instead of interpolating from `0°`, and uses shortest-arc angular delta across
  the `0° / 360°` boundary.

### 3. Fast Smooth Chroma-Reduction Gamut Mapping (`fromOKLCH`)
Naively clamping out-of-gamut linear RGB channels to `[0, 1]` shifts both hue
and perceptual lightness (notably turning saturated blues purple and yellows
muddy). Instead, `fromOKLCH`:

1. Precomputes the unit-hue LMS' ray direction `(dl, dm, ds)` **once** from
   `(cos H, sin H)`.
2. Tests the requested chroma `C` directly on a fast path (`[-1e-6, 1 + 1e-6]`
   tolerance), so every in-gamut color and round-trip finishes with zero search
   iterations.
3. For out-of-gamut coordinates, binary-searches chroma `c` in
   `[0, min(C, 0.4)]` (since the maximum sRGB OKLab chroma is `< 0.33`) for 16
   iterations (`< 6.1e-6` chroma precision), checking both `l', m', s' >= 0`
   and `r, g, b in [0, 1]`. Because the ray stays at fixed `(L, H)`, the mapped
   color preserves perceptual lightness and hue faithfully.

### 4. Linear-Space WCAG 2.1 Contrast Solver (`ensureContrast`)
A naive contrast solver constructs a `Color3` and runs `toLinear` + `fromLinear`
(`pow`) + `cos`/`sin` on every binary search step. Tingere avoids all of that:

1. **Fast path:** returns `fg` untouched if `contrastRatio(fg, bg) >= target`.
2. **Feasibility check:** computes `lightMax = 1.05 / (bgLum + 0.05)` and
   `darkMax = (bgLum + 0.05) / 0.05`. If neither reaches `target`, returns
   `pickInk(bg)` immediately.
3. **Direct linear-RGB search:** precomputes `(dl, dm, ds)` once and binary
   searches OKLCH lightness `L` over 18 iterations directly on linear `(r, g, b)`
   returned by `oklchToLinearGamut`, evaluating WCAG luminance as
   `0.2126 * r + 0.7152 * g + 0.0722 * b` with **zero `pow`, zero trig, and
   zero `Color3` allocations inside the loop**.
4. **Closest direction:** when both lighter and darker solutions are feasible,
   solves both and picks the smaller `|L - L0|` shift from `fg`.
5. **Float32 `Color3` quantization guard:** because Roblox `Color3` stores
   32-bit floats, a solution right on the `4.500000` boundary can quantize down
   to `4.4999995`. Tingere adds a `1e-5` luminance cushion and verifies the
   quantized `Color3` against `target` (falling back to white/black only if the
   boundary itself sits within `1e-5` of pure white/black), guaranteeing
   `contrastRatio(ensureContrast(fg, bg, minRatio), bg) >= minRatio` across the
   entire RGB cube.

### 5. Monotonic Adaptive 7-Stop Palette Ramps (`ramp`)
`ramp(accent, options)` precomputes the hue ray `(dl, dm, ds)` once for all 6
derived stops (zero closure allocations) and compresses the dark or light step
span proportionally whenever `accent` sits near `minLightness` or `maxLightness`
so `Dark3 < Dark2 < Dark1 < Base < Light1 < Light2 < Light3` stays strictly
monotonic instead of collapsing stops into duplicates. The returned 7-stop table
is frozen with `table.freeze`.

## Benchmark Results

Measured with [benchmarks/bench.luau](../benchmarks/bench.luau) under Lune
`0.10.4` (interpreted Luau, median of 7 rounds, 2 warmup rounds):

| Workload | Median ms | ns / op | ops / sec |
| --- | ---: | ---: | ---: |
| `fromHex` (100k) | 164.42 | 1,644.2 | 608,192 |
| `toHex` (100k) | 125.09 | 1,250.9 | 799,453 |
| `toOKLab + fromOKLab` (50k) | 101.80 | 2,035.9 | 491,181 |
| `toOKLCH + fromOKLCH` in-gamut (50k) | 138.18 | 2,763.6 | 361,841 |
| `fromOKLCH` out-of-gamut clip (20k) | 100.69 | 5,034.5 | 198,631 |
| `mixOKLab` (50k) | 165.35 | 3,306.9 | 302,395 |
| `mixOKLCH` (50k) | 272.69 | 5,453.8 | 183,358 |
| `luminance + contrastRatio` (100k) | 161.03 | 1,610.3 | 620,995 |
| `ensureContrast` fast path (100k) | 161.91 | 1,619.1 | 617,612 |
| `ensureContrast` solve (10k) | 214.85 | 21,485.2 | 46,544 |
| `ramp` 7-stop OKLCH (10k) | 195.03 | 19,503.2 | 51,274 |

Under Roblox's native Luau codegen (`--!native` + `--!optimize 2`), the scalar
floating-point loops in OKLab/OKLCH gamut mapping and linear contrast search
compile directly to native floating-point instructions without VM dispatch.
