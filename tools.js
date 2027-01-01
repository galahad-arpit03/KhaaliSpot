// Calculators. The sums match app/lib/core/rules.dart.
(() => {
  const $ = (id) => document.getElementById(id);
  const rupees = (n) => '₹' + Math.round(n).toLocaleString('en-IN');
  const set = (id, text) => { $(id).textContent = text; };
  const on = (ids, run) => {
    if (!$(ids[0])) return;
    ids.forEach((id) => $(id).addEventListener('input', run));
    run();
  };
  // 20% platform, 10% society, the rest to the owner.
  const split = (price, society) => {
    const fee = Math.round(price * 0.2), share = society ? Math.round(price * 0.1) : 0;
    return { fee, share, own: price - fee - share };
  };
  const lateFee = (minutes) => {
    let fee = 0;
    for (let i = 0; i < Math.ceil((minutes - 10) / 15); i++) fee += 50 + 25 * i;
    return Math.min(fee, 500);
  };
  const clock = (m) => `${Math.floor(m / 60) % 12 || 12}:${String(m % 60).padStart(2, '0')} ${m < 720 ? 'am' : 'pm'}`;

  on(['price', 'days', 'soc'], () => {
    const price = +$('price').value, days = +$('days').value, s = split(price, $('soc').checked);
    set('priceOut', rupees(price));
    set('daysOut', days);
    set('total', rupees(s.own * days));
    set('s1', rupees(s.own * days));
    set('s2', rupees(s.share * days));
    set('s3', rupees(s.fee * days));
    set('s4', rupees(s.own * days * 12));
    $('b1').style.flexGrow = s.own; $('b2').style.flexGrow = s.share; $('b3').style.flexGrow = s.fee;
  });
  on(['bays', 'sprice'], () => {
    const bays = +$('bays').value, price = +$('sprice').value, s = split(price, true);
    set('baysOut', bays);
    set('spriceOut', rupees(price));
    set('stotal', rupees(s.share * bays * 22));
    set('syear', rupees(s.share * bays * 22 * 12));
    set('smem', rupees(s.own * bays * 22));
  });
  on(['rate'], () => {
    const rate = +$('rate').value;
    set('rateOut', rupees(rate));
    [1, 5, 22].forEach((n) => set('p' + n, rupees(rate * n)));
  });
  on(['mins'], () => {
    const mins = +$('mins').value, step = Math.min(5, Math.max(0, Math.ceil((mins - 10) / 15)));
    set('minsOut', mins);
    set('fee', rupees(lateFee(mins)));
    [...$('bars').children].forEach((bar, i) => bar.classList.toggle('on', i === step));
  });
  on(['back'], () => {
    const back = +$('back').value;
    set('backOut', clock(back));
    $('back').setAttribute('aria-valuetext', clock(back));
    $('ret').querySelectorAll('[data-off]').forEach((b) => { b.textContent = clock(back + +b.dataset.off); });
  });
})();
