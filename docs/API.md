# Tingere API

- [Module](#module)
- [Hex and channel codecs](#hex-and-channel-codecs)
- [Linear sRGB](#linear-srgb)
- [HSL](#hsl)
- [OKLab and OKLCH](#oklab-and-oklch)
- [Perceptual operations and compositing](#perceptual-operations-and-compositing)
- [WCAG 2.1 accessibility](#wcag-21-accessibility)
- [Accessible palette ramps](#accessible-palette-ramps)
- [Exported types](#exported-types)

## Module

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tingere = require(ReplicatedStorage.Tingere)
```

| Member | Meaning |
| --- | --- |
| `Tingere.VERSION` | Version string (e.g. `"0.1.0"`). |

The returned module table is frozen (`table.freeze`).

## Hex and channel codecs

| Function | Signature | Meaning |
| --- | --- | --- |
| `Tingere.fromHex` | `(hex: string) -> Color3` | Parses `"#RRGGBB"`, `"RRGGBB"`, `"#RGB"`, or `"RGB"` (case-insensitive) into a `Color3`. Raises a clear error on invalid input. |
| `Tingere.tryFromHex` | `(hex: string) -> Color3?` | Same parsing rules as `fromHex`, returning `nil` instead of raising an error on invalid input. |
| `Tingere.toHex` | `(color: Color3, hash: boolean?) -> string` | Formats `color` as uppercase 6-digit hex, clamping channels to `[0, 1]` and rounding to nearest 8-bit integer. `hash` defaults to `true` (`"#RRGGBB"`); pass `false` for `"RRGGBB"`. |

```lua
local c = Tingere.fromHex("#3B82F6")
local short = Tingere.fromHex("f80") -- same as #FF8800
local maybe = Tingere.tryFromHex(userInput)
local withHash = Tingere.toHex(c) -- "#3B82F6"
local bare = Tingere.toHex(c, false) -- "3B82F6"
```

## Linear sRGB

Uses the exact IEC 61966-2-1 sRGB electro-optical transfer function (`0.04045` /
`0.0031308` thresholds, `12.92` linear slope, `2.4` gamma).

| Function | Signature | Meaning |
| --- | --- | --- |
| `Tingere.toLinear` | `(channel: number) -> number` | Converts one sRGB channel to linear light (`<= 0` clamps to `0`). |
| `Tingere.fromLinear` | `(channel: number) -> number` | Converts one linear-light channel to sRGB (`<= 0` clamps to `0`). |
| `Tingere.colorToLinear` | `(color: Color3) -> (number, number, number)` | Returns `(r, g, b)` linear-light channels for `color`. |
| `Tingere.colorFromLinear` | `(r: number, g: number, b: number) -> Color3` | Converts linear `(r, g, b)` back to a `Color3`, clamping each channel safely into `[0, 1]`. |

## HSL

| Function | Signature | Meaning |
| --- | --- | --- |
| `Tingere.toHSL` | `(color: Color3) -> (number, number, number)` | Converts `color` to `(h, s, l)` with `h` in `[0, 360)`, `s` in `[0, 1]`, and `l` in `[0, 1]`. Achromatic colors return `h = 0, s = 0`. |
| `Tingere.fromHSL` | `(h: number, s: number, l: number) -> Color3` | Converts `(h, s, l)` to `Color3`. `h` wraps modulo `360` (negative angles supported); `s` and `l` clamp to `[0, 1]`. |

## OKLab and OKLCH

Uses Bjorn Ottosson's exact OKLab forward and inverse transformation matrices.

| Function | Signature | Meaning |
| --- | --- | --- |
| `Tingere.toOKLab` | `(color: Color3) -> (number, number, number)` | Converts `color` to OKLab `(L, a, b)` with `L` in `[0, 1]`. |
| `Tingere.fromOKLab` | `(L: number, a: number, b: number) -> Color3` | Converts OKLab `(L, a, b)` to `Color3`, clamping linear channels safely to `[0, 1]`. |
| `Tingere.toOKLCH` | `(color: Color3) -> (number, number, number)` | Converts `color` to cylindrical OKLCH `(L, C, H)` with `H` in `[0, 360)`. Achromatic colors (`C < 1e-6`) return `C = 0, H = 0`. |
| `Tingere.fromOKLCH` | `(L: number, C: number, H: number) -> Color3` | Converts OKLCH `(L, C, H)` to `Color3`. If the target coordinate lies outside the sRGB gamut, smoothly reduces chroma via binary search at constant `L` and `H` so hue and perceptual lightness remain faithful. |

## Perceptual operations and compositing

| Function | Signature | Meaning |
| --- | --- | --- |
| `Tingere.over` | `(background: Color3, foreground: Color3, alpha: number) -> Color3` | Porter-Duff source-over compositing in sRGB (`alpha` clamped to `[0, 1]`). |
| `Tingere.mixOKLab` | `(a: Color3, b: Color3, t: number) -> Color3` | Perceptually uniform linear interpolation in OKLab (`t <= 0` returns `a`; `t >= 1` returns `b`). |
| `Tingere.mixOKLCH` | `(a: Color3, b: Color3, t: number) -> Color3` | Perceptual cylindrical interpolation in OKLCH using the shortest angular arc for hue. Achromatic endpoints (`C < 1e-6`) inherit the chromatic endpoint's hue instead of spinning through intermediate hues. |
| `Tingere.lighten` | `(color: Color3, amount: number) -> Color3` | Shifts OKLCH lightness by `+amount` (clamped to `[0, 1]`) while preserving hue and gamut-mapped chroma. |
| `Tingere.darken` | `(color: Color3, amount: number) -> Color3` | Shifts OKLCH lightness by `-amount` (clamped to `[0, 1]`) while preserving hue and gamut-mapped chroma. |
| `Tingere.saturate` | `(color: Color3, amount: number) -> Color3` | Increases OKLCH chroma by `+amount` (gamut-mapped smoothly at constant `L` and `H`). |
| `Tingere.desaturate` | `(color: Color3, amount: number) -> Color3` | Decreases OKLCH chroma by `-amount` (clamped at `0`, preserving `L` and `H`). |
| `Tingere.shiftHue` | `(color: Color3, degrees: number) -> Color3` | Rotates OKLCH hue by `degrees` (modulo `360`), leaving achromatic grays unchanged. |

## WCAG 2.1 accessibility

| Function | Signature | Meaning |
| --- | --- | --- |
| `Tingere.luminance` | `(color: Color3) -> number` | Exact WCAG 2.1 relative luminance (`0.2126 * R_lin + 0.7152 * G_lin + 0.0722 * B_lin`) in `[0, 1]`. |
| `Tingere.contrastRatio` | `(a: Color3, b: Color3) -> number` | Exact WCAG 2.1 contrast ratio `(L_light + 0.05) / (L_dark + 0.05)` in `[1, 21]`. Symmetric in `a` and `b`. |
| `Tingere.meetsAA` | `(fg: Color3, bg: Color3, largeText: boolean?) -> boolean` | `true` when `contrastRatio(fg, bg) >= 4.5` (or `>= 3.0` when `largeText` is `true`). |
| `Tingere.meetsAAA` | `(fg: Color3, bg: Color3, largeText: boolean?) -> boolean` | `true` when `contrastRatio(fg, bg) >= 7.0` (or `>= 4.5` when `largeText` is `true`). |
| `Tingere.pickInk` | `(bg: Color3, darkInk: Color3?, lightInk: Color3?) -> Color3` | Returns whichever of `darkInk` (default black) or `lightInk` (default white) has higher WCAG contrast against `bg`. |
| `Tingere.ensureContrast` | `(fg: Color3, bg: Color3, minRatio: number?) -> Color3` | Returns `fg` unchanged if it already meets `minRatio` (default `4.5`). Otherwise binary-searches OKLCH lightness preserving `fg`'s hue and chroma to find the closest color with `contrastRatio >= minRatio` against `bg`. Falls back to `pickInk(bg)` if no color in sRGB can reach `minRatio` against `bg`. |

## Accessible palette ramps

| Function | Signature | Meaning |
| --- | --- | --- |
| `Tingere.ramp` | `(accent: Color3, options: RampOptions?) -> Ramp` | Returns a frozen 7-stop ramp (`Dark3`, `Dark2`, `Dark1`, `Base`, `Light1`, `Light2`, `Light3`) in OKLCH space with monotonic perceptual lightness. `Base` is always the exact `accent` passed in. |

### `RampOptions` defaults

| Field | Default | Meaning |
| --- | --- | --- |
| `lightnessStep` | `0.10` | Default per-stop OKLCH lightness delta for both dark and light sides. |
| `darkStep` | `lightnessStep` | Override per-stop OKLCH lightness delta toward `Dark3`. |
| `lightStep` | `lightnessStep` | Override per-stop OKLCH lightness delta toward `Light3`. |
| `chromaScale` | `nil` | When set, overrides the default per-stop chroma multiplier for both sides. |
| `darkChromaScale` | `chromaScale or 0.92` | Per-stop chroma multiplier for `Dark1`..`Dark3` (`C * scale^k`). |
| `lightChromaScale` | `chromaScale or 0.88` | Per-stop chroma multiplier for `Light1`..`Light3` (`C * scale^k`). |
| `minLightness` | `0.06` | Soft lower lightness floor; if `Base` is close to `minLightness`, dark stops compress proportionally to preserve monotonicity. |
| `maxLightness` | `0.96` | Soft upper lightness ceiling; if `Base` is close to `maxLightness`, light stops compress proportionally to preserve monotonicity. |

## Exported types

```lua
export type RGB = { r: number, g: number, b: number }
export type HSL = { h: number, s: number, l: number }
export type OKLab = { L: number, a: number, b: number }
export type OKLCH = { L: number, C: number, H: number }

export type Ramp = {
	Dark3: Color3,
	Dark2: Color3,
	Dark1: Color3,
	Base: Color3,
	Light1: Color3,
	Light2: Color3,
	Light3: Color3,
}

export type RampOptions = {
	lightnessStep: number?,
	darkStep: number?,
	lightStep: number?,
	chromaScale: number?,
	darkChromaScale: number?,
	lightChromaScale: number?,
	minLightness: number?,
	maxLightness: number?,
}

export type Tingere = { ... }
```
