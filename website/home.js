(() => {
  const $ = (id) => document.getElementById(id);
  const rupees = (n) => '₹' + Math.round(n).toLocaleString('en-IN');

  // One bay through one day. Minutes since midnight.
  const LEAVE = 600, FREE = 660, END = 1050, HOME = 1080, MOVE = 34;
  const clamp = (v) => Math.min(1, Math.max(0, v));
  const ease = (t) => t * t * (3 - 2 * t);

  // 0 is parked, 1 is out of view. dir 1 drives off to the right.
  const place = (el, out, dir) => {
    const down = ease(clamp(out / 0.42)), turn = ease(clamp((out - 0.22) / 0.33)), along = clamp((out - 0.38) / 0.62);
    el.setAttribute('transform', `translate(${600 + dir * (along ** 1.5 * 1150 + turn * 40)} ${128 + down * 186}) rotate(${-dir * turn * 90})`);
  };
  const says = (m) => {
    if (m < LEAVE) return 'You’re home. Your car is in your bay.';
    if (m < FREE) return 'You leave for work. The bay is empty.';
    if (m < END) return 'A driver who booked is parked. You’re earning.';
    if (m < HOME) return 'The booking has ended. Your bay is clear.';
    return 'You’re home, and so is your car. You earned ₹105.';
  };
  const time = $('time'), play = $('play');
  const show = (m) => {
    place($('owner'), m < 840 ? (m - LEAVE) / MOVE : (HOME - m) / MOVE, 1);
    place($('guest'), m < 840 ? (FREE - m) / MOVE : (m - END) / MOVE, -1);
    const h = Math.floor(m / 60), mm = String(Math.floor(m % 60 / 5) * 5).padStart(2, '0');
    const label = `${h % 12 || 12}:${mm} ${h < 12 ? 'am' : 'pm'}`;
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
      const busy = [LEAVE, FREE - MOVE, END, HOME - MOVE].some((s) => minute > s - 4 && minute < s + MOVE + 4);
      minute += Math.min(t - last, 60) / 1000 * (busy ? 24 : 95);
      if (minute >= 1380) minute = 360;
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
  new IntersectionObserver(([e]) => { visible = e.isIntersecting; }).observe(document.querySelector('.scene'));
  const still = matchMedia('(prefers-reduced-motion: reduce)').matches;
  if (still) minute = 780;
  show(minute);
  setPlaying(!still);

  // Same split as the app: 20% platform, 10% society, the rest to the owner.
  const calc = () => {
    const price = +$('price').value, days = +$('days').value, soc = $('soc').checked;
    const fee = Math.round(price * 0.2), share = soc ? Math.round(price * 0.1) : 0, own = price - fee - share;
    $('priceOut').textContent = rupees(price);
    $('daysOut').textContent = days;
    $('total').textContent = $('s1').textContent = rupees(own * days);
    $('s2').textContent = rupees(share * days);
    $('s3').textContent = rupees(fee * days);
    $('b1').style.flexGrow = own; $('b2').style.flexGrow = share; $('b3').style.flexGrow = fee;
  };
  ['price', 'days', 'soc'].forEach((id) => $(id).addEventListener('input', calc));
  calc();
})();
