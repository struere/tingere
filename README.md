# Tingere

*Tingere*, Latin "to tint / dye". Fast, strictly typed color science,
OKLab/OKLCH perceptual mixing, WCAG 2.1 contrast solving, and accessible
palette ramp generation for Roblox and Luau.

Part of [Struere](https://github.com/struere). Zero runtime dependencies;
single-file `--!native` + `--!optimize 2` module built directly around Roblox's
`Color3`.

Release: [v0.1.2](https://github.com/struere/tingere/releases/tag/v0.1.2) · [Documentation & live demo](https://struere.github.io/tingere/)

## Quick start

### Hex, OKLCH & perceptual mixing

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tingere = require(ReplicatedStorage.Tingere)

local brand = Tingere.fromHex("#3B82F6")
local coral = Tingere.fromHex("#F43F5E")

-- Shortest-arc OKLCH interpolation with smooth chroma gamut mapping
local midpoint = Tingere.mixOKLCH(brand, coral, 0.5)
print(Tingere.toHex(midpoint))

-- Perceptual adjustments in OKLCH space
local hover = Tingere.lighten(brand, 0.08)
local pressed = Tingere.darken(brand, 0.08)
local complementary = Tingere.shiftHue(brand, 180)
```

### WCAG 2.1 contrast solving

```lua
local surface = Tingere.fromHex("#14161D")
local accent = Tingere.fromHex("#2563EB")

-- Check compliance
local ratio = Tingere.contrastRatio(accent, surface)
local okAA = Tingere.meetsAA(accent, surface)

-- Automatically pick dark or light ink with highest contrast
local labelInk = Tingere.pickInk(surface)

-- Adjust OKLCH lightness (preserving hue & chroma) until contrast >= 4.5:1
local accessibleAccent = Tingere.ensureContrast(accent, surface, 4.5)
```

### Accessible palette ramps

```lua
-- Frozen 7-stop OKLCH ramp with strictly monotonic perceptual lightness
local blue = Tingere.ramp(Tingere.fromHex("#3B82F6"))
-- blue.Dark3, blue.Dark2, blue.Dark1, blue.Base, blue.Light1, blue.Light2, blue.Light3

local badgeBg = blue.Dark2
local badgeText = Tingere.pickInk(badgeBg)
```

## Why Tingere

- **Exact perceptual color math.** Implements the IEC 61966-2-1 sRGB transfer
  function and Bjorn Ottosson's exact OKLab/OKLCH matrices. Out-of-gamut OKLCH
  colors are gamut-mapped by smooth chroma reduction at constant lightness and
  hue rather than naive per-channel RGB clipping.
- **Artifact-free mixing.** `mixOKLab` blends along straight perceptual lines;
  `mixOKLCH` takes the shortest angular arc across the `0° / 360°` seam and
  treats achromatic endpoints (black, white, grays) as hue-powerless so grays
  never spin through rainbow hues.
- **Guaranteed WCAG 2.1 contrast.** Exact relative luminance and contrast ratio
  (`[1, 21]`), AA/AAA predicates, `pickInk`, and `ensureContrast` which binary
  searches OKLCH lightness directly in linear RGB space (zero trig/pow inside
  the search loop, float32 quantization guard) and falls back to `pickInk` when
  a target ratio is mathematically unreachable.
- **Monotonic 7-stop ramps.** `ramp()` generates frozen 7-stop ramps
  (`Dark3..Base..Light3`) with adaptive step compression near black/white so
  lightness stays monotonic even for extreme accents.
- **Fast, zero-dependency, strictly typed.** Single file (`src/init.luau`),
  `--!native` + `--!optimize 2` + `--!strict`, zero closure allocations on hot
  paths, byte-level hex parsing, and strict Luau types verified with
  `luau-lsp`.

## Install

Download `Tingere.rbxm` from [the latest release](https://github.com/struere/tingere/releases/latest),
or build it yourself with the tools pinned in `rokit.toml`:

```sh
rokit install
lune run tools/verify.luau   # checks everything, then writes both models to build/
```

This produces:
- `build/Tingere.rbxm`: minified, with `--!native`, `--!optimize 2`, `--!strict`, and the Luau types kept.
- `build/Tingere-source.rbxm`: readable source.

Put it in `ReplicatedStorage` (or anywhere both sides can require it) under the
name `Tingere`.

## Documentation

- [docs/API.md](docs/API.md) — every function, parameter, guarantee, and exported type.
- [docs/DESIGN.md](docs/DESIGN.md) — color space math, gamut mapping, contrast solver architecture, and benchmarks.
- [CHANGELOG.md](CHANGELOG.md) — release history.

## Development

The tools are pinned in `rokit.toml` (`rokit install`). Run the same release
gate CI runs:

```sh
lune run tools/verify.luau
```

### Benchmarks

Benchmarks live in `benchmarks/bench.luau` (with optional Windows P-core
pinning via `benchmarks/pinned.ps1`):

```sh
lune run benchmarks/bench.luau
```

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File benchmarks/pinned.ps1 lune run benchmarks/bench.luau --rounds 11
```

### Documentation site

Built with Astro Starlight from the Markdown docs in this repository:

```sh
cd tools/site
npm ci
npm run dev      # live preview
npm run build    # sync docs, build, check links
```

## Licence

MIT. See [LICENSE](LICENSE).
