# The pen bench

A page for testing with a real pen. It asks for one word or letter after another, Spanish and English, shows what Escriba reads and why, and lets the writer say whether they wrote it right. Everything goes into one file on that computer. Nothing is sent anywhere.

## What the writer does

1. Open the page (below) and write in your own size and your own hand, joined or not.
2. Tap **Check** (or press Enter). The page shows the verdict, what it read, and the numbers behind it.
3. Tap **I wrote it right** or **I wrote it wrong**. This is about your writing, not about the app. Some wrong ones on purpose are useful too.
4. After 64 things (about ten minutes) it says thank you. Go on for 72 more, or not.
5. Tap **Save the file**. It is called like `escriba-pen-windows-chrome-2027-01-02-1830.json` and lies in the downloads.

The words come in the same order on every computer, so two recordings can be compared. Recordings stay in the browser through a reload, until **Start again**, which shows after saving.

If the page says in red that the pen arrives as a mouse or without pressure:
- **Windows**: Wacom Tablet Properties, the pen, Mapping: turn on "Use Windows Ink". Load the page again.
- **Linux**: plug the tablet in again and reload; else try the other browser. Firefox and Chrome get the pen from the system in different ways.

The file notes the system, browser, pointer type, pressure, tilt, points a second, screen and scaling.

## Where to open it

**Once it is released** (Windows, Linux, iPad; Chrome, Edge, Firefox, Safari): <https://escriba.tlatoani.net/?bench>. Nothing to install. No page links to it.

**Before that, a test build:**

- On any computer, the easiest: the address Cloudflare gives a branch that is not `main` (`preview_urls` in `wrangler.jsonc`), with `/?bench` behind it. This works on Windows with nothing installed. Somebody has to push the branch.
- On the Linux computer that has the project: `bash scripts/cf-build.sh`, then `python3 -m http.server 8080 -d build/web`, then open <http://localhost:8080/?bench>.
- On the Windows computer, from that Linux one: open `http://<address of the Linux computer>:8080/?bench` (same network; `ip -4 addr` shows the address). This only shows that the page works: over plain http browsers leave out part of the pen's points, and the page says so. For recordings use an https address.

## Reading a recording again

Put the files in `recordings/`, which git ignores, and run:

    tool/bench/replay.sh                 # all of recordings/
    tool/bench/replay.sh one.json two.json

It grades every attempt with the grader as it is now and prints a table: what the writer said, the verdict then and now (`*` where it changed), the size against the lines, and the numbers; then the shares accepted, unsure and refused, for words, letters, languages, print and run-on writing, sizes, and each file. Every right word is also taken for words it is not (a look-alike letter, a letter more or less, another word), to see that wrong ones stay out.

**Recordings are a person's handwriting. This repository is public: never commit one**, nor a picture or a test made from one without asking them. `recordings/` and `escriba-pen-*.json` are ignored by git.
