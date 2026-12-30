# Changelog

All notable changes to Tingere are documented here.

## 0.1.2 - 29 December 2026

- `lighten`, `darken`, `saturate`, `desaturate`, `ramp` and `ensureContrast` keep the hue as a direction
  instead of converting it to an angle and back. `lighten` and `saturate` are 1.05 times as fast in
  both modes, solving `ensureContrast` 1.12 times native, and `ramp` is a tie (Apple M1, Lune 0.11.2, median of 3 processes).
  Of 93,347 colors compared with 0.1.1, none differs as hex and 44 differ by at most 2e-12.
- Fixed `saturate` returning a duller color near blue, where sRGB has a gap along the chroma axis:
  `#0000FF` lost chroma. A color that cannot be made more vivid is now returned unchanged.

## 0.1.1 - 29 December 2026

- Hex parsing is about 10% faster interpreted and unchanged natively, with identical results (Lune timings). Loading the module takes about 1 µs longer.
- Exercise hex validation, contrast direction and endpoints, and ramp overrides in interpreted and native release specs.
- Run native benchmarks with code generation enabled and check native OKLCH gamut mapping in both release builds.

## 0.1.0 - 26 December 2026

Initial release of Tingere, part of [Struere](https://github.com/struere).

### Highlights
- **Zero-dependency single-file module (`src/init.luau`):** `--!native`, `--!optimize 2`, `--!strict`, frozen module table, strictly typed public exports (`RGB`, `HSL`, `OKLab`, `OKLCH`, `Ramp`, `RampOptions`, `Tingere`).
- **Hex & channel codecs:** zero-allocation byte-parsed `fromHex` (`#RRGGBB`, `RRGGBB`, `#RGB`, `RGB` with clear error messages), `tryFromHex`, and `toHex(color, hash?)`.
- **Linear sRGB & HSL:** exact IEC 61966-2-1 `toLinear`, `fromLinear`, `colorToLinear`, `colorFromLinear`, plus `toHSL` / `fromHSL`.
- **OKLab & OKLCH:** Bjorn Ottosson's exact matrices (`toOKLab`, `fromOKLab`, `toOKLCH`, `fromOKLCH`) with achromatic epsilon handling and smooth binary-search chroma-reduction gamut mapping at constant lightness and hue.
- **Perceptual operations & compositing:** `over`, `mixOKLab`, shortest-arc achromatic-safe `mixOKLCH`, `lighten`, `darken`, `saturate`, `desaturate`, and `shiftHue`.
- **WCAG 2.1 accessibility:** exact `luminance`, `contrastRatio`, `meetsAA`, `meetsAAA`, `pickInk`, and linear-space OKLCH contrast solver `ensureContrast` verified across 3,645 RGB-cube / surface combinations.
- **Accessible palette ramps:** frozen 7-stop monotonic OKLCH `ramp(accent, options?)` (`Dark3..Base..Light3`).
- **Strict verification gate:** `luau-lsp 1.70.1` strict type fixtures (`0` errors on valid, `17/17` expected errors on invalid), Darklua minification, Argon `.rbxm` models (`Tingere.rbxm`, `Tingere-source.rbxm`), and minified spec re-runs.
