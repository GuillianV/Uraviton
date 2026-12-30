// Probe only, not in the game: frames asked by a worker, drawn by the page into a detached canvas.
(() => {
	const canvas = document.getElementById("canvas");
	const surface = canvas.transferControlToOffscreen();
	canvas.getContext = (kind, options) => surface.getContext(kind, options);
	for (const side of ["width", "height"])
		Object.defineProperty(canvas, side, { get: () => surface[side], set: (value) => { surface[side] = value; } });
	const code = "const f = t => { postMessage(t); requestAnimationFrame(f); }; requestAnimationFrame(f);";
	const worker = new Worker(URL.createObjectURL(new Blob([code])));
	const state = window.sonde = { ticks: 0, drawn: 0, pageTicks: 0 };
	const pageFrame = window.requestAnimationFrame.bind(window);
	let waiting = new Map(), last = 0;
	window.requestAnimationFrame = (call) => { waiting.set(++last, call); return last; };
	window.cancelAnimationFrame = (id) => waiting.delete(id);
	worker.onmessage = () => {
		state.ticks++;
		if (!waiting.size) return;
		const calls = waiting;
		waiting = new Map();
		state.drawn++;
		for (const call of calls.values()) call(performance.now());
	};
	const count = () => { state.pageTicks++; pageFrame(count); };
	pageFrame(count);
})();
