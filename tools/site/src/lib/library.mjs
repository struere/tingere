// Everything on the site that is specific to this library.
// Benchmark ids match the first column of the table in docs/DESIGN.md.
export const LIBRARY = {
	id: 'tingere',
	name: 'Tingere',
	title: 'Color science for Roblox',
	description: 'Strictly typed color science for Roblox and Luau: OKLCH mixing, WCAG contrast and palette ramps.',
	summary:
		'Tingere is a color library for Roblox. Mix colors the way the eye expects, keep text readable on any background, and turn one accent into a full palette.',
	gettingStarted: 'Install Tingere, mix colors, fix contrast and build a palette.',
	design: 'OKLCH conversions, staying inside the screen gamut, and the contrast search.',
	tabs: ['Mixing', 'Contrast', 'Palettes'],
	readings: [
		{ label: 'Mix in OKLCH', benchmark: 'mixOKLCH (50k)' },
		{ label: 'Contrast ratio', benchmark: 'luminance + contrastRatio (100k)' },
		{ label: '7-stop palette', benchmark: 'ramp 7-stop OKLCH (10k)' },
	],
	benchmarks: {
		'fromHex (100k)': 'Parse hex',
		'toHex (100k)': 'Format hex',
		'toOKLab + fromOKLab (50k)': 'OKLab round trip',
		'toOKLCH + fromOKLCH in-gamut (50k)': 'OKLCH round trip',
		'fromOKLCH out-of-gamut clip (20k)': 'OKLCH, out of gamut',
		'mixOKLab (50k)': 'Mix in OKLab',
		'mixOKLCH (50k)': 'Mix in OKLCH',
		'luminance + contrastRatio (100k)': 'Contrast ratio',
		'ensureContrast fast path (100k)': 'Ensure contrast, already met',
		'ensureContrast solve (10k)': 'Ensure contrast, solved',
		'ramp 7-stop OKLCH (10k)': '7-stop palette',
	},
	capabilitiesTitle: 'What Tingere gets right',
	capabilities: [
		{
			title: 'Mixes that stay clean',
			text: 'Blending in OKLCH avoids the gray middle that plain RGB gives. Hue takes the short way round, and grays never pick up a stray tint.',
		},
		{
			title: 'Readable text',
			text: 'ensureContrast shifts a color lighter or darker until it meets the ratio you ask for, keeping its hue. If no shade can, it returns black or white, whichever reads better.',
		},
		{
			title: 'Palettes from one accent',
			text: 'ramp returns seven stops from dark to light around your color. Near black or white the steps shrink, so the order always holds.',
		},
		{
			title: 'Colors the screen can show',
			text: 'A color outside the display range loses saturation, not hue or lightness. Clipping channels, the usual shortcut, shifts both.',
		},
	],
};

export const ECOSYSTEM = [
	{ id: 'celer', name: 'Celer', role: 'Networking' },
	{ id: 'nuntiare', name: 'Nuntiare', role: 'Signals' },
	{ id: 'purgare', name: 'Purgare', role: 'Cleanup' },
	{ id: 'servare', name: 'Servare', role: 'Collections' },
	{ id: 'indicare', name: 'Indicare', role: 'Mouse' },
	{ id: 'fluere', name: 'Fluere', role: 'Reactive state' },
	{ id: 'movere', name: 'Movere', role: 'Animation' },
	{ id: 'premere', name: 'Premere', role: 'Input' },
	{ id: 'volvere', name: 'Volvere', role: 'Virtual lists' },
	{ id: 'tingere', name: 'Tingere', role: 'Color' },
	{ id: 'condere', name: 'Condere', role: 'Config' },
];
