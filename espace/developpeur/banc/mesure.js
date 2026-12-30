// Times every picture of the game, in the page: the gap since the one before, the time of the engine (processor), the time of the graphics card if the browser tells it.
// bench.open() begins a list and gives its number, bench.read(number) sums it up. mark() is called once from the game: the page has other callbacks than the engine's.
window.bench = window.bench || (() => {
  const gl = document.querySelector("canvas").getContext("webgl2");
  const timer = gl.getExtension("EXT_disjoint_timer_query_webgl2");
  const ask = window.requestAnimationFrame.bind(window);
  const lists = [];
  const store = gl.renderbufferStorageMultisample.bind(gl);
  let list = null, last = 0, running = null, engine = null, waiting = [];

  function collect() {
    if (!timer || !waiting.length) return;
    if (gl.getParameter(timer.GPU_DISJOINT_EXT)) {  // the card was disturbed: what is not read yet is wrong
      waiting.forEach(({ query }) => gl.deleteQuery(query));
      waiting = [];
    }
    while (waiting.length && gl.getQueryParameter(waiting[0].query, gl.QUERY_RESULT_AVAILABLE)) {
      const { query, owner } = waiting.shift();
      owner.card.push(gl.getQueryParameter(query, gl.QUERY_RESULT) / 1e6);
      gl.deleteQuery(query);
    }
  }

  gl.renderbufferStorageMultisample = (...asked) => {
    store(...asked);
    if (asked[2] === gl.RGBA8 || asked[2] === gl.RGB10_A2) bench.given = gl.getRenderbufferParameter(gl.RENDERBUFFER, gl.RENDERBUFFER_SAMPLES);
  };

  window.requestAnimationFrame = draw => ask(now => {
    if (draw !== engine) {
      running = draw;
      draw(now);
      running = null;
      return;
    }
    const owner = list;  // the engine may open another one in this picture
    if (owner && last) owner.gap.push(now - last);
    last = now;
    collect();
    const query = owner && timer ? gl.createQuery() : null;
    if (query) gl.beginQuery(timer.TIME_ELAPSED_EXT, query);
    const began = performance.now();
    draw(now);
    if (owner) owner.engine.push(performance.now() - began);
    if (query) {
      gl.endQuery(timer.TIME_ELAPSED_EXT);
      waiting.push({ query, owner });
    }
  });

  const mean = values => values.reduce((a, b) => a + b, 0) / values.length;
  return {
    given: 0,  // samples of each pixel in the last surface made for the colors: a phone may give 4 when 2 are asked
    allowed: format => [...gl.getInternalformatParameter(gl.RENDERBUFFER, gl[format], gl.SAMPLES)].map(count => count + "x").join(", ") || "aucun",
    mark: () => { engine = running; return engine !== null; },
    open: () => { list = { gap: [], engine: [], card: [] }; last = 0; return lists.push(list) - 1; },
    close: () => { list = null; },
    // Milliseconds. Without a picture: {images: 0}. Without an answer of the card, or only zeros: no « card ».
    read: number => {
      const { gap, engine, card } = lists[number];
      if (!gap.length) return JSON.stringify({ images: 0 });
      const sorted = [...gap].sort((a, b) => a - b);
      const rank = part => sorted[Math.min(sorted.length - 1, Math.ceil(part * sorted.length) - 1)];
      const found = { images: gap.length, mean: mean(gap), median: rank(0.5), p95: rank(0.95), worst: rank(1), engine: mean(engine) };
      if (card.length && mean(card) > 0) found.card = mean(card);
      return JSON.stringify(found);
    },
  };
})();
