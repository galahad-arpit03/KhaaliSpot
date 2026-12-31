"""Writes the HTML pages with one shared header and footer. Run: python3 build.py"""
SITE = "https://galahad-arpit03.github.io/KhaaliSpot/"
REPO = "https://github.com/galahad-arpit03/KhaaliSpot"
APK = REPO + "/releases/latest/download/KhaaliSpot.apk"


def page(name, title, desc, body, script="", noindex=False, base=""):
    here = lambda f: ' aria-current="page"' if f == name else ""
    return f"""<!doctype html>
<html lang="en-IN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>{title}</title>
<meta name="description" content="{desc}">
{'<meta name="robots" content="noindex">' if noindex else f'<link rel="canonical" href="{SITE}{"" if name == "index.html" else name}">'}
<meta property="og:type" content="website"><meta property="og:site_name" content="KhaaliSpot">
<meta property="og:title" content="{title}"><meta property="og:description" content="{desc}">
<meta property="og:image" content="{SITE}assets/share.png"><meta name="twitter:card" content="summary_large_image">
<meta name="theme-color" content="#14231f">
{base}<link rel="icon" href="assets/icon.svg" type="image/svg+xml"><link rel="apple-touch-icon" href="assets/icon-180.png">
<link rel="preload" href="assets/fonts/overpass.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="style.css">
</head>
<body>
<a class="skip" href="#main">Skip to content</a>
<header class="top"><div class="wrap">
<a class="brand" href="./"><img src="assets/mark-light.svg" alt="" width="29" height="32"><span>KhaaliSpot</span></a>
<nav aria-label="Main"><a href="./#how">How it works</a><a href="./#earn">Earnings</a><a href="./#societies">Societies</a><a class="keep" href="contact.html"{here("contact.html")}>Contact</a></nav>
<a class="btn" href="app/">Try the app</a>
</div></header>
<main id="main">
{body}
</main>
<footer><div class="wrap">
<a class="brand" href="./"><img src="assets/mark-light.svg" alt="" width="29" height="32"><span>KhaaliSpot</span></a>
<nav aria-label="Footer"><a href="app/">Web app</a><a href="{REPO}/releases">Downloads</a><a href="contact.html">Contact</a><a href="privacy.html">Privacy</a><a href="{REPO}">GitHub</a></nav>
<p>KhaaliSpot is in preview. Listings in the app are samples, and no real money changes hands yet.</p>
</div></footer>
{script}
</body>
</html>
"""


def car(id_, color, x=0, y=0):
    return f'<g id="{id_}" transform="translate({x} {y})"><rect x="-41" y="-84" width="82" height="168" rx="25" fill="{color}"/><path d="M-29 -42q29 -13 58 0l-5 25h-48zM-27 55h54l3 19q-30 9 -60 0z" fill="#14231f" opacity=".72"/></g>'


BAYS = "".join(f'<path d="M{75 + i * 150} 22V232"/>' for i in range(8))
CARS = "".join(
    car(f"c{i}", c, 150 + i * 150, 128)
    for i, c in [(0, "#6f8580"), (1, "#a9b7af"), (2, "#3f5a53"), (4, "#a9b7af"), (5, "#3f5a53"), (6, "#6f8580")]
)

INDEX = f"""
<section class="hero" aria-labelledby="h">
<div class="wrap copy">
<h1 id="h"><span>You’re at work.</span> <span>Your parking isn’t.</span></h1>
<div><p class="lede">KhaaliSpot rents out your bay for the hours it sits empty. A verified driver gets parking near work, and you get your space back before you’re home.</p>
<div class="btns"><a class="btn" href="app/">Try the app</a><a class="btn line" href="#earn">See what you’d earn</a></div></div>
</div>
<svg class="scene" viewBox="0 0 1200 420" preserveAspectRatio="xMidYMin slice" role="img" aria-label="A row of parking bays seen from above. The middle bay changes hands during the day.">
<rect width="1200" height="420" fill="#1d302b"/>
<g stroke="#f5f7f2" stroke-width="7" opacity=".9"><path d="M-400 22H1600"/>{BAYS}</g>
<path d="M-400 398H1600" stroke="#f5f7f2" stroke-width="5" stroke-dasharray="46 34" opacity=".35"/>
<circle id="spot" cx="600" cy="128" r="33" fill="#ffc52e"/>
{CARS}{car("owner", "#2fa777", 600, 128)}{car("guest", "#ffc52e", -900, 318)}
</svg>
<div class="wrap day">
<div class="day-row"><div class="clock" id="clock">8:00 am</div><p class="now" id="now">You’re home. Your car is in your bay.</p><button class="btn line play" id="play" type="button">Pause</button></div>
<label class="skip" for="time">Time of day</label>
<input class="range" id="time" type="range" min="360" max="1380" step="5" value="480">
<div class="ends" aria-hidden="true"><span>6 am</span><span>11 pm</span></div>
</div>
</section>

<section class="sec wrap" id="how">
<div class="duo">
<div class="side">
<figure class="phone"><img src="assets/shot-driver.webp" alt="App screen listing free parking spaces near Andheri East, with price, walking time and free hours" width="600" height="1298" loading="lazy"></figure>
<h2>Need parking?</h2>
<ol class="steps">
<li><b>Search near work</b>Set your hours. See every bay that’s free for all of them, on a list or a map.</li>
<li><b>Take a day or a pass</b>Book one day, five days, or a month of weekdays in the same bay.</li>
<li><b>Show your code</b>The guard checks a QR code or four digits. It works without internet.</li>
</ol>
</div>
<div class="side">
<figure class="phone"><img src="assets/shot-owner.webp" alt="App screen where an owner sets free days, hours and price, and sees the amount they receive" width="600" height="1298" loading="lazy"></figure>
<h2>Have a space?</h2>
<ol class="steps">
<li><b>Say when you’re away</b>Pick your days, when the bay is free, and when you’ll be back.</li>
<li><b>Set your price</b>You see your share before you list. Change it or pause whenever you like.</li>
<li><b>Get it back on time</b>Block any day you need the bay, or tell the driver you’re coming home early.</li>
</ol>
</div>
</div>
</section>

<section class="sec calc" id="earn"><div class="wrap">
<h2>What an empty bay could earn</h2>
<div class="grid">
<div>
<div class="field"><label for="price"><span>Price per day</span><output id="priceOut" for="price">₹150</output></label><input id="price" type="range" min="50" max="400" step="10" value="150"></div>
<div class="field"><label for="days"><span>Days booked a month</span><output id="daysOut" for="days">22</output></label><input id="days" type="range" min="1" max="26" value="22"></div>
<label class="check"><input id="soc" type="checkbox" checked><span>My bay is in a housing society, so the society gets a share</span></label>
</div>
<div class="sum">
<p>You’d receive each month</p><output id="total" aria-live="polite">₹2,310</output>
<div class="split" aria-hidden="true"><i id="b1" style="flex:70;background:#ffc52e"></i><i id="b2" style="flex:10;background:#2fa777"></i><i id="b3" style="flex:20;background:#6f8580"></i></div>
<dl><div><dt><span class="key" style="background:#ffc52e"></span>You</dt><dd id="s1">₹2,310</dd></div><div><dt><span class="key" style="background:#2fa777"></span>Your society</dt><dd id="s2">₹330</dd></div><div><dt><span class="key" style="background:#6f8580"></span>KhaaliSpot</dt><dd id="s3">₹660</dd></div></dl>
</div>
</div>
<p class="muted" style="margin-top:28px;max-width:70ch">An estimate from planned pricing, before tax. What you earn depends on your area and how often the bay is booked.</p>
</div></section>

<section class="sec wrap back">
<div class="grid">
<div><h2>The bay is yours when you get home</h2><p class="lede" style="margin-top:20px">One evening of finding a stranger’s car in your space would be one too many. So every booking ends before you’re due back. Here’s an evening when you return at 6.</p></div>
<ol class="stops">
<li><b class="t">4:30 pm</b><span>The driver gets a reminder on their phone, and another at 5:15.</span></li>
<li><b class="t">5:30 pm</b><span>The booking ends, half an hour before you’re home.</span></li>
<li><b class="t">5:41 pm</b><span>Still there? After a 10-minute grace, late fees start at ₹50 and rise every 15 minutes.</span></li>
<li><b class="t">6:00 pm</b><span>You park.</span></li>
</ol>
</div>
</section>

<section class="sec soc" id="societies"><div class="wrap grid">
<div><h2>Societies stay in charge</h2><p class="lede" style="margin-top:20px">Paying for a bay doesn’t always give someone the right to rent it out. So no society bay goes live without the society’s written approval.</p><a class="btn" href="contact.html?topic=society">Talk to us about your society</a></div>
<ul>
<li><b>One car, one bay, one time</b>Entry is tied to a number plate, not to whoever turns up.</li>
<li><b>A share of every booking</b>The plan sets aside 10% for the society’s own funds.</li>
<li><b>No barriers to install</b>A guard checks the code against the vehicle.</li>
<li><b>Your rules</b>Committees will set the hours and how many outside cars are allowed.</li>
</ul>
</div></section>

<section class="sec get" id="download"><div class="wrap grid">
<div><h2>Take it for a drive</h2><p class="lede">The preview runs from first search to final checkout, using sample listings and pretend payments. Sign in with any valid-looking number and the code 123456.</p>
<div class="btns"><a class="btn" href="{APK}">Download for Android</a><a class="btn line" href="app/">Open in your browser</a></div>
<p style="margin-top:20px;max-width:60ch">On iPhone, use the browser version and choose Share, then Add to Home Screen. Android will ask you to allow installs from your browser, because the app isn’t on the Play Store yet.</p></div>
<svg class="big" viewBox="96 76 326 360" aria-hidden="true"><g fill="none" stroke="#14231f" stroke-width="58"><path d="M137 92V420"/><path d="M350 113 207 256 350 399"/></g><circle cx="364" cy="256" r="46" fill="#fff"/></svg>
</div></section>

<section class="sec wrap"><div class="faq">
<h2>Fair questions</h2>
<div>
<details open><summary>Can I book real parking today?</summary><p>Not yet. This is a working preview with sample spaces, made to test the idea with owners, drivers and societies. Real bookings start after payments, checks and the first neighbourhood are in place.</p></details>
<details><summary>I rent my flat. Can I list its parking?</summary><p>Only with your landlord’s consent, and your society’s approval if it controls the bay. The app asks who controls the space before it can be listed.</p></details>
<details><summary>What if someone is in the space I booked?</summary><p>Report it from your booking. You can move to a nearby bay at no extra cost, or get that day refunded with ₹50 credit.</p></details>
<details><summary>What if I need my bay back early?</summary><p>Block the day in advance, or send an early-return notice. The driver can move, or take a refund for that day.</p></details>
<details><summary>Can I cancel?</summary><p>Days that start more than 12 hours from now are refunded in full. Later ones are refunded at half.</p></details>
<details><summary>Who covers damage?</summary><p>Insurance is being worked out and won’t be promised until a policy exists. In the app, drivers can take photos on the way in and out.</p></details>
</div></div></section>
"""

CONTACT = f"""
<section class="page wrap contact">
<div><h1>Contact us</h1>
<p class="lede" style="margin:20px 0 30px">Own a bay, need one, or sit on a society committee? Tell us where you are and what would make this useful to you.</p>
<h3>Other ways</h3>
<p style="margin-top:8px">Browse <a href="{REPO}/issues">questions others have asked</a>, or read the <a href="./#download">download notes</a> if the app won’t install.</p>
<p id="mail" hidden style="margin-top:12px">Prefer email? <a></a></p>
</div>
<form id="form" novalidate>
<div><label for="topic">I’m writing about</label><select id="topic"><option value="owner">Renting out my space</option><option value="driver">Finding parking</option><option value="society">My housing society</option><option value="employer">Parking for my staff</option><option value="bug">A problem with the app</option><option value="other">Something else</option></select></div>
<div><label for="area">Area and city</label><input id="area" autocomplete="off" maxlength="80" placeholder="Andheri East, Mumbai"></div>
<div><label for="msg">Message</label><textarea id="msg" maxlength="1500" required aria-describedby="err"></textarea><span class="err" id="err" role="alert"></span></div>
<p class="warn" id="note">Your message opens as a post on GitHub, where <b>anyone can read it</b>. Leave out phone numbers, addresses and vehicle numbers. You’ll need a free GitHub account.</p>
<button class="btn" type="submit" id="send">Continue on GitHub</button>
<p id="done" role="status" hidden></p>
</form>
</section>
"""

PRIVACY = f"""
<section class="page wrap prose">
<h1>Privacy</h1>
<p class="lede" style="margin-top:20px">The preview has no accounts server. What you type into the app stays on your device.</p>
<h2>In the app</h2><p>Your name, phone number, vehicles, bookings and photos are saved only on the phone or browser you use. Signing out deletes them. No SMS is sent and no payment is taken.</p>
<h2>Location, camera and notifications</h2><p>Each is optional. Location is used once, to centre your search. The app doesn’t send it to us. Photos stay on your device.</p>
<h2>Other services</h2><p>Maps load from OpenStreetMap, which receives your IP address and the map area you view. The browser version loads its display engine and some fonts from Google. This website and the downloads are hosted by GitHub, which keeps standard server logs. Get directions opens Google Maps.</p>
<h2>This website</h2><p>No cookies, no analytics and no ads. The contact form sends nothing by itself: it opens a draft on GitHub that you choose to post.</p>
<h2>When real bookings start</h2><p>We’ll need more, such as identity and vehicle checks. This page will change before that happens.</p>
<h2>Questions</h2><p><a href="contact.html">Contact us</a>.</p>
<p class="muted" style="margin-top:36px">Last updated 1 January 2027</p>
</section>
"""

LOST = """
<section class="page wrap lost"><h1>This bay is empty</h1><p class="lede">The page you’re after isn’t parked here.</p><a class="btn" href="./">Go to the home page</a></section>
"""

pages = {
    "index.html": page("index.html", "KhaaliSpot: rent out your parking while you’re away", "Rent out your parking bay for the hours it sits empty, or find a bay near work. Try the KhaaliSpot preview for Android and the web.", INDEX, '<script src="home.js" defer></script>'),
    "contact.html": page("contact.html", "Contact KhaaliSpot", "Get in touch about renting out a parking space, finding one, or bringing KhaaliSpot to your housing society.", CONTACT, '<script src="contact.js" defer></script>'),
    "privacy.html": page("privacy.html", "Privacy at KhaaliSpot", "What the KhaaliSpot preview stores, where it stays, and which other services it uses.", PRIVACY),
    "404.html": page("404.html", "Page not found | KhaaliSpot", "This page does not exist.", LOST, noindex=True, base='<base href="/KhaaliSpot/">\n').replace('href="#main"', 'href="/KhaaliSpot/404.html#main"'),
}
for name, html in pages.items():
    with open(name, "w", encoding="utf-8") as f:
        f.write(html)
with open("robots.txt", "w") as f:
    f.write(f"User-agent: *\nAllow: /\nSitemap: {SITE}sitemap.xml\n")
with open("sitemap.xml", "w") as f:
    f.write('<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">' + "".join(f"<url><loc>{SITE}{p}</loc></url>" for p in ["", "contact.html", "privacy.html"]) + "</urlset>\n")
