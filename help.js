(() => {
  const $ = (id) => document.getElementById(id);
  const items = [...document.querySelectorAll('#qs details')];
  $('q').addEventListener('input', () => {
    const words = $('q').value.toLowerCase().split(/\s+/).filter(Boolean);
    let found = 0;
    items.forEach((d) => {
      const text = d.textContent.toLowerCase(), hit = words.every((w) => text.includes(w));
      d.hidden = !hit;
      d.open = hit && words.length > 0;
      found += hit;
    });
    document.querySelectorAll('.group').forEach((g) => { g.hidden = !g.querySelector('details:not([hidden])'); });
    $('none').hidden = found > 0;
    $('count').textContent = words.length ? `${found} ${found === 1 ? 'answer' : 'answers'}` : '';
  });
})();
