(() => {
  // Add an address here to send messages by email instead of GitHub.
  const EMAIL = '';
  const REPO = 'https://github.com/galahad-arpit03/KhaaliSpot';
  const $ = (id) => document.getElementById(id);

  const topic = new URLSearchParams(location.search).get('topic');
  if ([...$('topic').options].some((o) => o.value === topic)) $('topic').value = topic;

  if (EMAIL) {
    $('note').hidden = true;
    $('send').textContent = 'Continue in your email app';
    const a = $('mail').querySelector('a');
    a.href = 'mailto:' + EMAIL;
    a.textContent = EMAIL;
    $('mail').hidden = false;
  }

  $('form').addEventListener('submit', (e) => {
    e.preventDefault();
    const msg = $('msg').value.trim(), short = msg.length < 10;
    $('msg').setAttribute('aria-invalid', short);
    $('err').textContent = short ? 'Write a sentence or two so we know how to help.' : '';
    if (short) return $('msg').focus();

    const label = $('topic').selectedOptions[0].text, area = $('area').value.trim();
    const title = area ? `${label}: ${area}` : label;
    const url = EMAIL
      ? `mailto:${EMAIL}?subject=${encodeURIComponent(title)}&body=${encodeURIComponent(msg)}`
      : `${REPO}/issues/new?title=${encodeURIComponent(title)}&body=${encodeURIComponent(msg)}`;
    $('done').hidden = false;
    $('done').textContent = 'Your draft is ready in a new tab. Nothing is sent until you post it. If it didn’t open, use this link: ';
    const a = document.createElement('a');
    a.href = url; a.target = '_blank'; a.rel = 'noopener'; a.textContent = 'open my draft';
    $('done').append(a);
    window.open(url, '_blank', 'noopener');
  });
})();
