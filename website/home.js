(() => {
  const $ = (id) => document.getElementById(id);

  // One bay through one day. Minutes since midnight.
  const LEAVE = 600, FREE = 660, END = 1050, HOME = 1080, BAY = 920;
  const clamp = (v) => Math.min(1, Math.max(0, v));
  const mix = (a, b, t) => a.map((v, i) => Math.round(v + (b[i] - v) * t));
  // [minute, top of sky, bottom of sky]
  const SKY = [[360, [255, 205, 178], [255, 238, 214]], [500, [191, 224, 255], [234, 245, 255]], [960, [176, 216, 255], [232, 245, 255]], [1090, [255, 178, 138], [255, 228, 190]], [1200, [176, 166, 238], [255, 200, 190]]];
  const TRAINS = [430, 620, 790, 960, 1110];

  const drive = (el, out) => {
    const t = clamp(out);
    el.setAttribute('transform', `translate(${BAY - t * t * (3 - 2 * t) * 1100} 560)`);
    el.style.visibility = t === 1 ? 'hidden' : '';
  };
  const says = (m) => {
    if (m < LEAVE) return 'You’re home. Your car is in your bay.';
    if (m < FREE) return 'You leave for work. The bay is empty.';
    if (m < END) return 'A driver who booked is parked. You’re earning.';
    if (m < HOME) return 'The booking has ended. Your bay is clear.';
    return 'You’re home, and so is your car. You earned ₹105.';
  };
  const time = $('time'), play = $('play'), hero = $('hero');
  const show = (m) => {
    drive($('owner'), m < 840 ? (m - LEAVE) / 30 : (HOME - m) / 24);
    drive($('guest'), m < 840 ? (FREE - m) / 26 : (m - END) / 20);
    const i = Math.max(1, SKY.findIndex((s) => s[0] >= m)), a = SKY[i - 1], b = SKY[i], t = clamp((m - a[0]) / (b[0] - a[0]));
    hero.style.setProperty('--air', `rgb(${mix(a[1], b[1], t)})`);
    hero.style.setProperty('--low', `rgb(${mix(a[2], b[2], t)})`);
    hero.classList.toggle('lit', m < 400 || m > 1085);
    const sun = (m - 360) / 800;
    $('sunny').setAttribute('transform', `translate(${sun * sun * 400 - 60} ${(sun - 0.5) ** 2 * 1300 - 30})`);
    const train = TRAINS.find((s) => m >= s && m < s + 50);
    $('train').setAttribute('transform', `translate(${train ? -260 + (m - train) * 24 : -400} 0)`);
    $('tag').textContent = m >= FREE - 4 && m < END ? 'Booked' : m >= LEAVE + 10 && m < HOME - 4 ? 'Free' : 'Yours';
    const shown = Math.floor(m / 5) * 5, h = Math.floor(shown / 60);
    const label = `${h % 12 || 12}:${String(shown % 60).padStart(2, '0')} ${h < 12 ? 'am' : 'pm'}`;
    $('clock').textContent = label;
    const text = says(m);
    if ($('now').textContent !== text) $('now').textContent = text;
    time.value = m;
    time.setAttribute('aria-valuetext', `${label}. ${text}`);
  };

  let minute = 480, playing = false, last = 0, visible = true;
  const frame = (t) => {
    if (!playing) return;
    if (visible && last) {
      // Slow down around the moments when a car moves.
      const busy = [LEAVE, FREE - 26, END, HOME - 24].some((s) => minute > s - 4 && minute < s + 32);
      minute += Math.min(t - last, 60) / 1000 * (busy ? 16 : 70);
      if (minute >= 1200) minute = 360;
      show(minute);
    }
    last = t;
    requestAnimationFrame(frame);
  };
  const setPlaying = (on) => {
    playing = on;
    last = 0;
    play.textContent = on ? 'Pause' : 'Play the day';
    if (on) requestAnimationFrame(frame);
  };
  play.addEventListener('click', () => setPlaying(!playing));
  time.addEventListener('input', () => { setPlaying(false); minute = +time.value; show(minute); });
  new IntersectionObserver(([e]) => { visible = e.isIntersecting; }).observe(hero);
  const still = matchMedia('(prefers-reduced-motion: reduce)').matches;
  if (still) minute = 780;
  show(minute);
  setPlaying(!still);

  // App tour
  const tabs = [...document.querySelectorAll('#tour button')];
  tabs.forEach((tab) => tab.addEventListener('click', () => {
    tabs.forEach((x) => x.setAttribute('aria-pressed', x === tab));
    $('tourImg').src = `assets/app-${tab.dataset.img}.webp`;
    $('tourImg').alt = tab.dataset.alt;
  }));
})();
