// Tingere.ramp and pickInk, for the browser. Channels are rounded to 32-bit
// floats, as Color3 stores them.
export type Rgb = [r: number, g: number, b: number];
type Hue = [dl: number, dm: number, ds: number];

const EPS = 1e-6;
const clamp01 = (x: number) => Math.min(1, Math.max(0, x));
const color = (r: number, g: number, b: number): Rgb => [Math.fround(r), Math.fround(g), Math.fround(b)];
const toLinear = (c: number) => (c <= 0 ? 0 : c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4);
const fromLinear = (c: number) => (c <= 0 ? 0 : c >= 1 ? 1 : c <= 0.0031308 ? c * 12.92 : 1.055 * c ** (1 / 2.4) - 0.055);

export function parseHex(hex: string): Rgb {
	const n = parseInt(hex.slice(1), 16);
	return color((n >> 16) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255);
}

export function toHex(c: Rgb): string {
	return `#${c.map((x) => Math.floor(clamp01(x) * 255 + 0.5).toString(16).padStart(2, '0')).join('')}`.toUpperCase();
}

function toOklch(c: Rgb): [L: number, C: number, H: number] {
	const [r, g, b] = c.map((x) => toLinear(clamp01(x)));
	const l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
	const m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
	const s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
	const a = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s;
	const bb = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s;
	const L = 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s;
	const C = Math.hypot(a, bb);
	return C < EPS ? [L, 0, 0] : [L, C, Math.atan2(bb, a)];
}

function linearAt(L: number, C: number, [dl, dm, ds]: Hue): { rgb: Rgb; low: number } {
	const l_ = L + C * dl;
	const m_ = L + C * dm;
	const s_ = L + C * ds;
	const l = l_ ** 3;
	const m = m_ ** 3;
	const s = s_ ** 3;
	return {
		rgb: [
			4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
			-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
			-0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s,
		],
		low: Math.min(l_, m_, s_),
	};
}

const inside = (p: { rgb: Rgb; low: number }, eps: number) => p.low >= -eps && p.rgb.every((x) => x >= -eps && x <= 1 + eps);

/** Lowers chroma until the color fits on screen, keeping lightness and hue. */
function stop(L: number, C: number, hue: Hue): Rgb {
	const out = (rgb: Rgb) => color(fromLinear(rgb[0]), fromLinear(rgb[1]), fromLinear(rgb[2]));
	const gray = clamp01(L) ** 3;
	if (L <= 0 || L >= 1 || C < EPS) return out([gray, gray, gray]);
	const asked = linearAt(L, C, hue);
	if (inside(asked, 1e-6)) return out(asked.rgb);
	let lo = 0;
	let hi = Math.min(C, 0.4);
	let best: Rgb = [gray, gray, gray];
	for (let i = 0; i < 16; i++) {
		const mid = (lo + hi) / 2;
		const p = linearAt(L, mid, hue);
		if (inside(p, 0)) {
			lo = mid;
			best = p.rgb;
		} else {
			hi = mid;
		}
	}
	return out(best);
}

export const STOPS = ['Dark3', 'Dark2', 'Dark1', 'Base', 'Light1', 'Light2', 'Light3'] as const;

export function ramp(accent: Rgb): Rgb[] {
	const [L, C, H] = toOklch(accent);
	const cos = Math.cos(H);
	const sin = Math.sin(H);
	const hue: Hue =
		C < EPS
			? [0, 0, 0]
			: [
					0.3963377774 * cos + 0.2158037573 * sin,
					-0.1055613458 * cos - 0.0638541728 * sin,
					-0.0894841775 * cos - 1.291485548 * sin,
				];
	const minL = L > 0.06 ? 0.06 : L * 0.15;
	const maxL = L < 0.96 ? 0.96 : L + (1 - L) * 0.85;
	const dark = Math.min(0.3, L - minL) / 3;
	const light = Math.min(0.3, maxL - L) / 3;
	const darker = [3, 2, 1].map((n) => stop(L - dark * n, C * 0.92 ** n, hue));
	const lighter = [1, 2, 3].map((n) => stop(L + light * n, C * 0.88 ** n, hue));
	return [...darker, accent, ...lighter];
}

const luminance = (c: Rgb) => 0.2126 * toLinear(clamp01(c[0])) + 0.7152 * toLinear(clamp01(c[1])) + 0.0722 * toLinear(clamp01(c[2]));

/** Black or white text for `bg`, and its WCAG contrast ratio. */
export function pickInk(bg: Rgb): { ink: '#000000' | '#FFFFFF'; ratio: number } {
	const l = luminance(bg);
	const white = 1.05 / (l + 0.05);
	const black = (l + 0.05) / 0.05;
	return white >= black ? { ink: '#FFFFFF', ratio: white } : { ink: '#000000', ratio: black };
}
