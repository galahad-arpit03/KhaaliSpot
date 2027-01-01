"""Builds the website from src/. Run: python3 build.py"""
from pathlib import Path

SITE = "https://galahad-arpit03.github.io/KhaaliSpot/"
REPO = "https://github.com/galahad-arpit03/KhaaliSpot"
APK = REPO + "/releases/latest/download/KhaaliSpot.apk"
HERE = Path(__file__).parent

# file: (title, description, scripts)
PAGES = {
    "index.html": ("KhaaliSpot: rent out your parking while you’re at work", "Rent out your parking bay for the hours it sits empty, or find a bay near work. Try the KhaaliSpot preview on Android or the web.", ["home.js", "tools.js"]),
    "owners.html": ("Rent out your parking space | KhaaliSpot", "What you can list, whose permission you need, what you could earn, and how your bay is free again before you’re home.", ["tools.js"]),
    "drivers.html": ("Find parking near work | KhaaliSpot", "Book a day, five days or a month of weekday parking. See pass prices, gate entry, late fees and refunds.", ["tools.js"]),
    "societies.html": ("Parking for housing societies | KhaaliSpot", "How a housing society could approve, control and share in the income from bays that sit empty all day.", ["tools.js"]),
    "help.html": ("Help and questions | KhaaliSpot", "Install the KhaaliSpot preview, try a full parking day, and find answers about booking, listing, money and privacy.", ["help.js"]),
    "contact.html": ("Contact KhaaliSpot", "Get in touch about renting out a parking space, finding one, or bringing KhaaliSpot to your housing society.", ["contact.js"]),
    "privacy.html": ("Privacy at KhaaliSpot", "What the KhaaliSpot preview stores, where it stays, and which other services it uses.", []),
    "404.html": ("Page not found | KhaaliSpot", "This page does not exist.", []),
}
NAV = [("owners.html", "Owners"), ("drivers.html", "Drivers"), ("societies.html", "Societies"), ("help.html", "Help"), ("contact.html", "Contact")]


def page(name):
    title, desc, scripts = PAGES[name]
    lost = name == "404.html"
    body = (HERE / "src" / name).read_text(encoding="utf-8")
    links = "".join(f'<a href="{f}"{" aria-current=page" if f == name else ""}>{t}</a>' for f, t in NAV)
    url = SITE + ("" if name == "index.html" else name)
    html = f"""<!doctype html>
<html lang="en-IN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>{title}</title>
<meta name="description" content="{desc}">
{'<meta name="robots" content="noindex"><base href="/KhaaliSpot/">' if lost else f'<link rel="canonical" href="{url}">'}
<meta property="og:type" content="website"><meta property="og:site_name" content="KhaaliSpot">
<meta property="og:title" content="{title}"><meta property="og:description" content="{desc}">
<meta property="og:image" content="{SITE}assets/share.png"><meta name="twitter:card" content="summary_large_image">
<meta name="theme-color" content="#1740c9">
<link rel="icon" href="assets/icon.svg" type="image/svg+xml"><link rel="apple-touch-icon" href="assets/icon-180.png">
<link rel="preload" href="assets/fonts/anek.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="style.css">
</head>
<body>
<a class="skip" href="{'/KhaaliSpot/404.html' if lost else ''}#main">Skip to content</a>
<header class="top"><div class="wrap">
<a class="brand" href="./"><img src="assets/mark-light.svg" alt="" width="29" height="32"><span>KhaaliSpot</span></a>
<nav class="wide" aria-label="Main">{links}</nav>
<a class="btn sun" href="app/">Try the app</a>
<details class="menu"><summary>Menu</summary><nav aria-label="Menu">{links}</nav></details>
</div></header>
<main id="main">
{body}
</main>
<footer><div class="wrap">
<div><a class="brand" href="./"><img src="assets/mark-light.svg" alt="" width="29" height="32"><span>KhaaliSpot</span></a>
<p>KhaaliSpot is in preview. Listings in the app are samples, and no real money changes hands yet.</p></div>
<nav aria-label="For you"><b>For you</b>{links}</nav>
<nav aria-label="The app"><b>The app</b><a href="app/">Open in browser</a><a href="{APK}">Download for Android</a><a href="{REPO}/releases">All versions</a></nav>
<nav aria-label="More"><b>More</b><a href="privacy.html">Privacy</a><a href="{REPO}">Code on GitHub</a><a href="{REPO}/issues">Report a bug</a></nav>
</div></footer>
{"".join(f'<script src="{s}" defer></script>' for s in scripts)}
</body>
</html>
"""
    return html.replace("{{APK}}", APK).replace("{{REPO}}", REPO)


for name in PAGES:
    (HERE / name).write_text(page(name), encoding="utf-8")
(HERE / "robots.txt").write_text(f"User-agent: *\nAllow: /\nSitemap: {SITE}sitemap.xml\n")
urls = "".join(f"<url><loc>{SITE}{'' if p == 'index.html' else p}</loc></url>" for p in PAGES if p != "404.html")
(HERE / "sitemap.xml").write_text(f'<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">{urls}</urlset>\n')
