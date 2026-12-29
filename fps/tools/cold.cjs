// Works out who leaves the cold east of the gala when, and who waits where
// outside, so that nobody walks through anybody else. Whoever reaches a door
// first goes to the farthest place behind it. Prints the table COLD for gala.gd.
//   node fps/tools/cold.cjs ways.json [seconds] [seed]
// The ways come from cold.gd. Not every seed ends without a conflict, so start
// several at once and keep the best. Lengths are steps of ten centimetres.
const fs = require("fs");
const guests = JSON.parse(fs.readFileSync(process.argv[2])), N = guests.length;
const SECONDS = +process.argv[3] || 25, NEAR = 0.46; // Metres between two guests.
const DOORS = [[15.25, -10.65], [10.5, 8.35]]; // To the salon and to the foyer.
let seed = +process.argv[4] || 7;
const random = () => (seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296;
const all = [...Array(N).keys()], far = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1]);

const spots = guests.map(g => g.line[g.line.length - 1]);
const side = guests.map((g, i) => g.line[0][1] < 0 && spots[i][1] < -9 ? 0 : 1);
// Where a way passes its door: up to there it stays, only the end is changed.
const bend = guests.map((g, i) => {
	let best = 0, least = Infinity;
	g.line.forEach((p, k) => {
		const d = Math.abs(p[1] - DOORS[side[i]][1]) + Math.abs(p[0] - DOORS[side[i]][0]) * 0.2;
		if (d < least) { least = d; best = k; }
	});
	return best;
});

let ways, known;
function lay(place) {
	ways = guests.map((g, i) => {
		const line = g.line.slice(0, bend[i] + 1), a = line[line.length - 1], b = spots[place[i]], l = far(a, b);
		for (let k = 1; k <= Math.ceil(l / 0.1); k++) {
			const t = Math.min(1, k * 0.1 / l);
			line.push([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]);
		}
		return line;
	});
	known = new Map();
}

// Walks both ways at once, i leaves d steps after j. Standing guests do not count.
function together(i, j, d, meet) {
	const a = ways[i], b = ways[j], at = (line, k) => line[Math.max(0, Math.min(line.length - 1, k))];
	for (let k = Math.min(0, d); k <= Math.max(b.length, a.length + d); k++)
		if (k - d > 0 && k - d < a.length - 1 || k > 0 && k < b.length - 1) meet(far(at(a, k - d), at(b, k)));
}
function clash(i, j, d) {
	const key = (i * N + j) * 2000 + d + 1000;
	if (!known.has(key)) {
		let sum = 0;
		together(i, j, d, gap => { if (gap < NEAR) sum += (NEAR - gap) / NEAR + 0.2; });
		known.set(key, sum);
	}
	return known.get(key);
}

const cost = (start, i, v) => all.reduce((sum, j) => j === i ? sum : sum + clash(i, j, v - start[j]), 0) * 40 + v * 0.02;
const total = start => all.reduce((sum, i) => { for (let j = 0; j < i; j++) sum += clash(i, j, start[i] - start[j]); return sum; }, 0);
function assign(start) {
	const place = [];
	for (const s of [0, 1]) {
		const mine = all.filter(i => side[i] === s);
		const free = [...mine].sort((a, b) => far(spots[b], DOORS[s]) - far(spots[a], DOORS[s]));
		mine.sort((a, b) => start[a] + bend[a] - start[b] - bend[b]).forEach((i, n) => place[i] = free[n]);
	}
	return place;
}

const until = Date.now() + SECONDS * 1000;
let best = null;
for (let turn = 0; Date.now() < until; turn++) {
	const start = bend.map(b => Math.max(6, Math.round(b * 0.4 + random() * 70 - 35))), latest = [130, 150, 170, 190][turn % 4];
	let place = assign(start);
	lay(place);
	for (let sweep = 0; sweep < 18; sweep++) {
		let changed = false;
		for (const i of [...all].sort(() => random() - 0.5)) {
			let value = start[i], least = cost(start, i, value);
			for (let v = 6; v <= latest; v++) {
				const c = cost(start, i, v);
				if (c < least - 1e-9) { least = c; value = v; }
			}
			if (value !== start[i]) { start[i] = value; changed = true; }
		}
		const next = assign(start);
		if (sweep < 9 && next.some((v, i) => v !== place[i])) { lay(place = next); changed = true; }
		if (!changed) break;
	}
	const conflicts = total(start), longest = Math.max(...start.map((v, i) => v + ways[i].length - 1)) / 10;
	if (!best || conflicts * 1000 + longest < best.conflicts * 1000 + best.longest) best = { conflicts, longest, start: [...start], place: [...place] };
}

lay(best.place);
let gap = Infinity;
for (const i of all) for (let j = 0; j < i; j++) together(i, j, best.start[i] - best.start[j], v => gap = Math.min(gap, v));
const cells = best.start.map((v, i) => `[${v / 10},${guests[best.place[i]].guest}]`);
for (let k = 0; k < N; k += 5) console.log("\t" + cells.slice(k, k + 5).join(",") + (k + 5 < N ? "," : ""));
console.log(`conflicts ${best.conflicts.toFixed(2)}, closest ${gap.toFixed(2)} m, longest ${best.longest.toFixed(1)} m`);
