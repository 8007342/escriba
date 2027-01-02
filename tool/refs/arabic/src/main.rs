//! arabic-refs — writes the reference strokes of Arabic letters and words
//! into assets/refs/arab/<codepoints>.json, for the stroke-order demo.
//!
//!   cargo run --release -- <repo root> [--preview sheet.png] [text ...]
//!
//! The order and direction come from docs/research/arabic-stroke-order/
//! ductus.json (published sources); templates.json corrects where a waypoint
//! lies on this font's drawing, never the order. The geometry comes from the
//! model font: every text is shaped (HarfBuzz rules), drawn, thinned to its
//! centreline, and the template is walked along that centreline by the
//! cheapest path that keeps its position and direction.
//!
//! A text is written only when all its letter forms have two independent
//! sources that agree, the path stays on the line and it covers the ink.
//! The rest is listed and shown without a demo.
use rustybuzz::{Direction, Face, UnicodeBuffer, script, ttf_parser};
use arabic_refs::*;
use serde_json::{Value, json};
use std::collections::BTreeMap;

struct Fit { strokes: Vec<(String, Vec<P>)>, mask: Mask, adv: f64, sources: Vec<String>, problems: Vec<String> }

/// A letter between joiners is drawn as inside a word.
const JOINER: char = '\u{200d}';
const NEVER_FORWARD: &str = "اأإآدذرزوؤىة";

/// What carries a hamza, and its own form: the carrier is written first, the
/// hamza after the word with the dots (Wightwick and Gaafar, ductus.md).
fn carrier(c: char, form: &str) -> Option<char> {
    match c { 'أ' | 'إ' => Some('ا'), 'ؤ' => Some('و'), 'ئ' => Some(if form == "initial" || form == "medial" { 'ي' } else { 'ى' }), _ => None }
}

/// Follows the centreline on from the end of [path] as far as nothing in
/// [seen] or the path itself has been: a curled tail.
fn run_on(m: &Mask, line: &[usize], path: &mut Vec<P>, seen: &[P]) {
    let end = *path.last().unwrap();
    let Some(&at) = line.iter().min_by(|a, b| dist(m.pos(**a), end).total_cmp(&dist(m.pos(**b), end))) else { return };
    if dist(m.pos(at), end) > 2.0 { return; }
    let been = |i: usize| { let p = m.pos(i); seen.iter().chain(path.iter()).any(|q| dist(p, *q) < 1.6) };
    let free: std::collections::HashSet<usize> = line.iter().copied().filter(|&i| !been(i)).collect();
    let mut from: BTreeMap<usize, usize> = BTreeMap::from([(at, at)]);
    let (mut q, mut last) = (std::collections::VecDeque::from([(at, 0)]), at);
    // Two steps through what the path's own width hides.
    while let Some((i, hid)) = q.pop_front() { for j in m.around(i) { if line.contains(&j) && !from.contains_key(&j) && (free.contains(&j) || hid < 2) {
        from.insert(j, i); if free.contains(&j) { last = j; } q.push_back((j, if free.contains(&j) { 9 } else { hid + 1 })); } } }
    let mut on = vec![]; let mut k = last;
    while k != at { on.push(m.pos(k)); k = from[&k]; }
    // A shorter rest is the corner of a slanted end.
    if (0.13 * RES..0.35 * RES).contains(&(on.len() as f64)) { path.extend(on.into_iter().rev()); }
}

fn fit(face: &Face, forms: &Value, fixes: &Value, text: &str) -> Fit {
    let k = RES / face.units_per_em() as f64;
    let mut buf = UnicodeBuffer::new();
    buf.push_str(text);
    buf.set_direction(Direction::RightToLeft);
    buf.set_script(script::ARABIC);
    let g = rustybuzz::shape(face, &[], buf);
    let (mut pen, mut all) = (0.0, vec![]);
    let mut by_char: BTreeMap<usize, Vec<Vec<P>>> = BTreeMap::new();
    for (info, p) in g.glyph_infos().iter().zip(g.glyph_positions()) {
        let mut o = Outline { polys: vec![], cur: (0.0, 0.0), dx: pen + p.x_offset as f64, dy: p.y_offset as f64, k };
        face.outline_glyph(ttf_parser::GlyphId(info.glyph_id as u16), &mut o);
        all.extend(o.polys.iter().cloned());
        by_char.entry(info.cluster as usize).or_default().extend(o.polys);
        pen += p.x_advance as f64;
    }
    let mut problems: Vec<String> = vec![];
    // The hamza over or under its carrier: the outermost outline of its letter.
    let mut hamzas: Vec<(char, Vec<P>)> = vec![];
    for (i, c) in text.char_indices() { if !"أإؤئ".contains(c) { continue; }
        let polys = by_char.entry(i).or_default();
        let mid = |n: usize| { let b = bounds(polys[n].iter().copied()); (b.1 + b.3) / 2.0 * if c == 'إ' { -1.0 } else { 1.0 } };
        let Some(n) = (0..polys.len()).min_by(|&a, &b| mid(a).total_cmp(&mid(b))).filter(|_| polys.len() > 1) else { problems.push(format!("{c}: its hamza is not drawn apart")); continue };
        let h = polys.remove(n);
        all.retain(|p| p != &h);
        hamzas.push((c, h));
    }
    // Dots are the small filled contours (neighbours may touch); a hole in a
    // loop turns the other way.
    let turn = |p: &Vec<P>| (0..p.len()).map(|i| { let (a, b) = (p[i], p[(i + 1) % p.len()]); a.0 * b.1 - b.0 * a.1 }).sum::<f64>().signum();
    let size = |p: &Vec<P>| { let b = bounds(p.iter().copied()); (b.2 - b.0).max(b.3 - b.1) };
    let filled = all.iter().max_by(|a, b| size(a).total_cmp(&size(b))).map(turn).unwrap();
    // Two dots are often one outline: a pair of touching diamonds. The
    // small teeth of joined letters are as small, but stand on the line.
    let is_dot = |p: &Vec<P>| { let b = bounds(p.iter().copied()); turn(p) == filled && (size(p) < 0.17 * RES || (b.2 - b.0 < 0.36 * RES && b.3 - b.1 < 0.2 * RES && (b.3 < -0.08 * RES || b.1 > -0.02 * RES))) };
    let (dot_polys, ink): (Vec<_>, Vec<_>) = all.iter().cloned().partition(is_dot);
    let mask = Mask::draw(&ink, bounds(all.iter().flatten().copied()));
    let mut dots: Vec<(f64, f64, f64)> = dot_polys.iter().flat_map(|p| {
        let b = bounds(p.iter().copied());
        if size(p) < 0.17 * RES { return vec![((b.0 + b.2) / 2.0, (b.1 + b.3) / 2.0, size(p))]; }
        let mid = (b.0 + b.2) / 2.0;
        [true, false].map(|left| { let h = bounds(resample(p, 1.0).into_iter().filter(|q| (q.0 < mid) == left)); ((h.0 + h.2) / 2.0, (h.1 + h.3) / 2.0, h.2 - h.0) }).to_vec()
    }).collect();
    let mut bodies: Vec<(f64, Vec<usize>)> = mask.parts().into_iter().map(|p| (bounds(p.iter().map(|&i| mask.pos(i))).2, p)).collect();
    bodies.sort_by(|a, b| b.0.total_cmp(&a.0));
    // Letters and forms, piece by piece.
    let chars: Vec<(usize, char)> = text.char_indices().filter(|x| x.1 != JOINER).collect();
    let (led, goes_on) = (text.starts_with(JOINER) as usize, text.ends_with(JOINER) as usize);
    let mut pieces: Vec<Vec<(usize, char)>> = vec![vec![]];
    for &(i, c) in &chars { pieces.last_mut().unwrap().push((i, c)); if NEVER_FORWARD.contains(c) { pieces.push(vec![]); } }
    pieces.retain(|p| !p.is_empty());
    // A mark drawn apart inside its letter (the mark of kaf) is no piece.
    let mut marks: Vec<Vec<usize>> = vec![];
    while bodies.len() > pieces.len() {
        let bs: Vec<(f64, f64, f64, f64)> = bodies.iter().map(|(_, p)| bounds(p.iter().map(|&i| mask.pos(i)))).collect();
        let inside = |a: usize| (0..bs.len()).any(|o| o != a && bs[a].0 >= bs[o].0 && bs[a].2 <= bs[o].2 && bs[a].1 >= bs[o].1 && bs[a].3 <= bs[o].3);
        let Some(m) = (0..bs.len()).filter(|&a| inside(a)).min_by_key(|&a| bodies[a].1.len()) else { break };
        marks.push(bodies.remove(m).1);
    }
    let mut loops: Vec<((f64, f64, f64, f64), String)> = vec![];
    if pieces.len() != bodies.len() { problems.push(format!("{} pieces, {} bodies drawn", pieces.len(), bodies.len())); }
    let (mut strokes, mut late, mut sources): (Vec<(String, Vec<P>)>, Vec<(String, Vec<P>)>, Vec<String>) = (vec![], vec![], vec![]);
    let (mut want_dots, mut rounds): (Vec<usize>, Vec<Vec<P>>) = (vec![], vec![]);
    for (piece, (_, part)) in pieces.iter().zip(&bodies) {
        let line = mask.thin(part);
        let (mut runs, mut lates): (Vec<Vec<P>>, Vec<Vec<P>>) = (vec![vec![]], vec![]);
        let mut skip = false;
        for (n, &(i, c)) in piece.iter().enumerate() {
            if skip { skip = false; continue; }
            let form = match (n + led, piece.len() + led + goes_on) { (_, 1) => "isolated", (0, _) => "initial", (n, l) if n + 1 == l => "final", _ => "medial" };
            // Lam and a following alif are written as one figure.
            let lam_alif = c == 'ل' && piece.get(n + 1).is_some_and(|x| x.1 == 'ا');
            if c == 'ل' && piece.get(n + 1).is_some_and(|x| "أإآ".contains(x.1)) { problems.push("لا with a hamza or madda: no order".into()); }
            skip = lam_alif;
            let (c, dotless) = match carrier(c, form) { Some(k) => (k, true), None => (c, false) };
            let key = if lam_alif { format!("لا.{}", if n == 0 { "isolated" } else { "final" }) } else { format!("{c}.{form}") };
            let form = if lam_alif { if n == 0 { "isolated" } else { "final" } } else { form };
            let Some(f) = forms.get(&key) else { problems.push(format!("{key}: no order")); continue };
            let src: Vec<String> = f["sources"].as_array().unwrap().iter().map(|s| s.as_str().unwrap().to_string()).filter(|s| s != "background").collect();
            if src.len() < 2 || f["confidence"] == "low" { problems.push(format!("{key}: {} source(s), {}", src.len(), f["confidence"].as_str().unwrap())); }
            // Before ر and ز the font draws the head of م without its eye.
            if c == 'م' && form == "initial" && piece.get(n + 1).is_some_and(|x| "رز".contains(x.1)) { problems.push("م before ر: its loop is filled in by the font".into()); }
            if let Some(why) = fixes["hold"].get(&key) { problems.push(format!("{key} held: {}", why.as_str().unwrap())); }
            for s in src { if !sources.contains(&s) { sources.push(s); } }
            // The letter's box: its own ink without dots.
            let mut polys = by_char.get(&i).cloned().unwrap_or_default();
            if lam_alif { polys.extend(by_char.get(&piece[n + 1].0).cloned().unwrap_or_default()); }
            let own: Vec<P> = polys.iter().filter(|p| { let b = bounds(p.iter().copied()); (b.2 - b.0).max(b.3 - b.1) >= 0.17 * RES && !is_dot(p) }).flatten().copied().collect();
            if own.is_empty() { problems.push(format!("{key}: drawn inside a ligature")); continue; }
            let b = bounds(own.into_iter());
            let half = 0.035 * RES;
            // BOXES=1: where the letter's box lies on a one-row preview sheet, to place waypoints.
            if std::env::var("BOXES").is_ok() { let z = (360.0 / mask.w as f64).min(360.0 / mask.h as f64).min(std::env::var("ZOOM").ok().and_then(|z| z.parse().ok()).unwrap_or(1.6));
                println!("{text} {key}: x = {:.0} + {:.0} u, y = {:.0} + {:.0} v", 20.0 + (b.0 + half - mask.ox) * z, (b.2 - b.0 - 2.0 * half) * z, 20.0 + (b.1 + half - mask.oy) * z, (b.3 - b.1 - 2.0 * half) * z); }
            if let Some(l) = f["loop"].as_str() { loops.push((b, l.to_string())); }
            let body = f["body"].as_str().unwrap();
            let fix = fixes.get(&key).or_else(|| fixes.get(format!("{body}.{form}")));
            // Dotted letters leave room for their dots in ductus.json: only
            // the body's own extent counts here.
            let e = match fix { Some(_) => (0.0, 0.0, 1.0, 1.0), None => bounds(f["strokes"].as_array().unwrap().iter().filter(|s| s["kind"] == "body" || s["kind"] == "late")
                .flat_map(|s| s["waypoints"].as_array().unwrap().clone()).map(|w| (w[0].as_f64().unwrap(), w[1].as_f64().unwrap()))) };
            let place = |w: &Value| -> P { let (x, y) = ((w[0].as_f64().unwrap() - e.0) / (e.2 - e.0).max(0.2), (w[1].as_f64().unwrap() - e.1) / (e.3 - e.1).max(0.2));
                (b.0 + half + x * (b.2 - b.0 - 2.0 * half), b.1 + half + y * (b.3 - b.1 - 2.0 * half)) };
            let given: Vec<(String, Value)> = match fix {
                Some(Value::Array(a)) => a.iter().map(|s| (s["kind"].as_str().unwrap_or("body").to_string(), s["waypoints"].clone())).collect(),
                _ => f["strokes"].as_array().unwrap().iter().filter(|s| s["kind"] != "dot").map(|s| (s["kind"].as_str().unwrap().to_string(), s["waypoints"].clone())).collect(),
            };
            let mut first = true;
            for (kind, w) in given {
                if kind == "mark" {
                    // Fitted in the mark's own box, on its own centreline.
                    let within = |m: &Vec<usize>| { let c = bounds(m.iter().map(|&i| mask.pos(i))); let c = ((c.0 + c.2) / 2.0, (c.1 + c.3) / 2.0); c.0 > b.0 && c.0 < b.2 && c.1 > b.1 && c.1 < b.3 };
                    let Some(at) = marks.iter().position(within) else { problems.push(format!("{key}: its mark is not drawn apart")); continue };
                    let part = marks.remove(at);
                    let (mb, e) = (bounds(part.iter().map(|&i| mask.pos(i))), bounds(w.as_array().unwrap().iter().map(|w| (w[0].as_f64().unwrap(), w[1].as_f64().unwrap()))));
                    let pts: Vec<P> = w.as_array().unwrap().iter().map(|w| (mb.0 + half + (w[0].as_f64().unwrap() - e.0) / (e.2 - e.0) * (mb.2 - mb.0 - 2.0 * half), mb.1 + half + (w[1].as_f64().unwrap() - e.1) / (e.3 - e.1) * (mb.3 - mb.1 - 2.0 * half))).collect();
                    let mline = mask.thin(&part);
                    let mut path = walk(&mask, &mline, &resample(&pts, STEP));
                    to_tip(&mask, &mline, &mut path); path.reverse(); to_tip(&mask, &mline, &mut path); path.reverse();
                    let gap = mline.iter().map(|&i| path.iter().map(|q| dist(mask.pos(i), *q)).fold(f64::MAX, f64::min)).fold(0.0, f64::max) / RES;
                    if gap > 0.09 { problems.push(format!("{key}: mark ink {gap:.2} em from the path")); }
                    late.push(("late".into(), smooth(&path)));
                    continue;
                }
                let pts: Vec<P> = w.as_array().unwrap().iter().map(place).collect();
                if kind == "body" { if !first { runs.push(vec![]); } runs.last_mut().unwrap().extend(pts); first = false; } else { lates.push(pts); }
            }
            want_dots.push(if dotless { 0 } else { f["strokes"].as_array().unwrap().iter().filter(|s| s["kind"] == "dot").count() });
        }
        let mut covered: Vec<P> = vec![];
        let whole = lates.is_empty();
        for (kind, group) in [("body", runs), ("late", lates)] { for (nth, mut r) in group.into_iter().enumerate() { if r.len() < 2 { continue; }
            let mut t = resample(&r, STEP);
            let mut path = walk(&mask, &line, &t);
            // A letter joined to nothing on its right still shows the joint:
            // the pen comes in by the end the template does not reach.
            if led > 0 && whole && nth == 0 && kind == "body" {
                let far = |p: &P| path.iter().map(|q| dist(*p, *q)).fold(f64::MAX, f64::min);
                let tip = line.iter().map(|&i| mask.pos(i)).max_by(|a, b| far(a).total_cmp(&far(b))).unwrap();
                if far(&tip) > 0.04 * RES && tip.0 > r[0].0 - 0.1 * RES {
                    r.insert(0, tip);
                    t = resample(&r, STEP);
                    path = walk(&mask, &line, &t);
                }
            }
            to_tip(&mask, &line, &mut path); path.reverse(); to_tip(&mask, &line, &mut path); path.reverse();
            if kind == "body" { let seen = covered.clone(); run_on(&mask, &line, &mut path, &seen); }
            let off = t.iter().map(|p| path.iter().map(|q| dist(*p, *q)).fold(f64::MAX, f64::min)).fold(0.0, f64::max) / RES;
            if off > 0.16 { problems.push(format!("template {off:.2} em off the line")); }
            if kind == "body" { rounds.push(path.clone()); }
            covered.extend(path.iter());
            if kind == "body" { strokes.push((kind.into(), smooth(&path))); } else { late.push((kind.into(), smooth(&path))); }
        } }
        // Ink the path never visits (short spurs of the thinning aside).
        let gap = line.iter().map(|&i| covered.iter().map(|q| dist(mask.pos(i), *q)).fold(f64::MAX, f64::min)).fold(0.0, f64::max) / RES;
        // The roof of an initial ج begins in a hairline that runs down to the
        // line: the pen starts at its top.
        let hairline = piece.len() + goes_on > 1 && "جحخ".contains(piece[0].1);
        if gap > if hairline { 0.12 } else { 0.09 } { problems.push(format!("ink {gap:.2} em from the path")); }
    }
    // Every loop has one path round it, clockwise: all sources agree on that
    // except for ه and one textbook on م.
    for e in eyes(&mask) {
        let (cw, ccw) = rounds.iter().map(|p| turns(p, e)).max_by(|a, b| a.0.max(a.1).total_cmp(&b.0.max(b.1))).unwrap_or_default();
        if std::env::var("LOOPS").is_ok() { println!("{text}  loop: {cw:.0}° clockwise, {ccw:.0}° counter-clockwise"); }
        // Where the sources say so, a loop turns the other way (final ه)
        // or is closed by two strokes that cross (لا).
        let rule = loops.iter().find(|(b, _)| e.0 > b.0 && e.0 < b.2 && e.1 > b.1 && e.1 < b.3).map(|(_, l)| l.as_str());
        if rule == Some("open") { continue; }
        if rule == Some("counter-clockwise") { if ccw < 280.0 || cw > 200.0 { problems.push(format!("loop goes {ccw:.0}° counter-clockwise, {cw:.0}° back")); } continue; }
        if cw < 280.0 || ccw > 200.0 { problems.push(format!("loop goes {cw:.0}° clockwise, {ccw:.0}° back")); }
    }
    let wanted: usize = want_dots.iter().sum();
    if wanted != dots.len() { problems.push(format!("{wanted} dots expected, {} drawn", dots.len())); }
    strokes.extend(late);
    let mut after: Vec<(f64, Vec<P>)> = vec![];
    for (c, h) in &hamzas {
        let m = Mask::draw(std::slice::from_ref(h), bounds(h.iter().copied()));
        let Some(part) = m.parts().into_iter().max_by_key(|p| p.len()) else { continue };
        let line = m.thin(&part);
        let w: Vec<P> = forms["ء.isolated"]["strokes"][0]["waypoints"].as_array().unwrap().iter().map(|w| (w[0].as_f64().unwrap(), w[1].as_f64().unwrap())).collect();
        let b = bounds(line.iter().map(|&i| m.pos(i)));
        let pts: Vec<P> = w.iter().map(|w| (b.0 + w.0 * (b.2 - b.0), b.1 + w.1 * (b.3 - b.1))).collect();
        let mut path = walk(&m, &line, &resample(&pts, STEP / 2.0));
        to_tip(&m, &line, &mut path); path.reverse(); to_tip(&m, &line, &mut path); path.reverse();
        let gap = line.iter().map(|&i| path.iter().map(|q| dist(m.pos(i), *q)).fold(f64::MAX, f64::min)).fold(0.0, f64::max) / RES;
        if gap > 0.06 { problems.push(format!("{c}: hamza ink {gap:.2} em from the path")); }
        after.push((b.2, smooth(&path)));
    }
    after.sort_by(|a, b| b.0.total_cmp(&a.0));
    // Dots right to left, letter by letter; within three, the pair first.
    dots.sort_by(|a, b| b.0.total_cmp(&a.0));
    let mut groups: Vec<Vec<(f64, f64, f64)>> = vec![];
    for d in dots { match groups.last_mut() {
        Some(g) if g.iter().any(|e| dist((e.0, e.1), (d.0, d.1)) < 0.2 * RES) => g.push(d), _ => groups.push(vec![d]) } }
    for g in &mut groups { if g.len() == 3 { g.sort_by(|a, b| b.1.total_cmp(&a.1)); if g[1].0 > g[0].0 { g.swap(0, 1); } } }
    for d in groups.into_iter().flatten() { let r = d.2 * 0.18; strokes.push(("dot".into(), vec![(d.0 + r, d.1 - r), (d.0, d.1), (d.0 - r, d.1 + r)])); }
    strokes.extend(after.into_iter().map(|(_, p)| ("late".to_string(), p)));
    // The sheet shows the whole word, the hamza too.
    all.extend(hamzas.into_iter().map(|(_, h)| h));
    let mask = Mask::draw(&all, bounds(all.iter().flatten().copied()));
    Fit { strokes, mask, adv: pen * k, sources, problems }
}

fn preview(path: &str, fits: &[(String, Fit)]) {
    let (cw, ch, cols) = (400usize, 400usize, 6usize);
    let rows = fits.len().div_ceil(cols);
    let (w, h) = (cw * cols, ch * rows);
    let mut img = vec![255u8; w * h * 3];
    let mut dot = |x: f64, y: f64, r: f64, c: [u8; 3]| { for yy in (y - r) as i64..=(y + r) as i64 { for xx in (x - r) as i64..=(x + r) as i64 {
        if xx >= 0 && yy >= 0 && (xx as usize) < w && (yy as usize) < h && dist((xx as f64, yy as f64), (x, y)) <= r { let i = (yy as usize * w + xx as usize) * 3; img[i..i + 3].copy_from_slice(&c); } } } };
    for (n, (_, f)) in fits.iter().enumerate() {
        let (ox, oy) = (((n % cols) * cw) as f64, ((n / cols) * ch) as f64);
        let z = (360.0 / f.mask.w as f64).min(360.0 / f.mask.h as f64).min(std::env::var("ZOOM").ok().and_then(|z| z.parse().ok()).unwrap_or(1.6));
        let to = |p: P| (ox + 20.0 + (p.0 - f.mask.ox) * z, oy + 20.0 + (p.1 - f.mask.oy) * z);
        for i in 0..f.mask.px.len() { if f.mask.px[i] { let p = to(f.mask.pos(i)); dot(p.0, p.1, z * 0.8, [205, 205, 205]); } }
        for (kind, s) in &f.strokes { let r = resample(s, 1.0); let n = r.len() as f64;
            for (i, p) in r.iter().enumerate() { let t = i as f64 / n; let p = to(*p); dot(p.0, p.1, 2.2, if kind == "late" { [230, 140, 0] } else { [(220.0 * (1.0 - t)) as u8, 30, (230.0 * t) as u8] }); }
            let p = to(s[0]); dot(p.0, p.1, 5.0, [0, 160, 60]); }
        if !f.problems.is_empty() { for i in 0..20 { dot(ox + 8.0 + i as f64, oy + 8.0, 4.0, [255, 0, 0]); } }
    }
    let mut e = png::Encoder::new(std::fs::File::create(path).unwrap(), w as u32, h as u32);
    e.set_color(png::ColorType::Rgb);
    e.write_header().unwrap().write_image_data(&img).unwrap();
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let root = args.first().expect("usage: arabic-refs <repo root> [--preview sheet.png] [text ...]").clone();
    let sheet = args.iter().position(|a| a == "--preview").map(|i| args[i + 1].clone());
    let only: Vec<String> = args[1..].iter().filter(|a| !a.starts_with("--") && Some(*a) != sheet.as_ref()).cloned().collect();
    let read = |p: &str| -> Value { serde_json::from_str(&std::fs::read_to_string(format!("{root}/{p}")).unwrap()).unwrap() };
    let font = std::fs::read(format!("{root}/assets/fonts/script/Amiri-Regular.ttf")).unwrap();
    let face = Face::from_slice(&font, 0).unwrap();
    let mut forms = serde_json::Map::new();
    let mut letters = vec![];
    for l in read("docs/research/arabic-stroke-order/ductus.json")["letters"].as_object().unwrap().values() {
        let g = l["glyph"].as_str().unwrap();
        letters.push(g.to_string());
        for (name, f) in l["forms"].as_object().unwrap() { forms.insert(format!("{g}.{name}"), f.clone()); }
    }
    let fixes = read("tool/refs/arabic/templates.json");
    let mut texts = letters.clone();
    // Every Arabic word the practice cards can ask for.
    let domains = read("assets/content/domains.json");
    let list = |v: &Value| v.as_array().cloned().unwrap_or_default();
    // And every letter as it stands inside a word: a scribble asks for those.
    texts.extend(letters.iter().filter(|l| l.chars().count() == 1 && *l != "ء").flat_map(|l| {
        let (before, after) = (format!("{JOINER}{l}"), format!("{l}{JOINER}"));
        if NEVER_FORWARD.contains(l.as_str()) { vec![before] } else { vec![format!("{before}{JOINER}"), before, after] }
    }));
    let mut words: Vec<Value> = list(&domains["shortWords"]["ar"]).iter().map(|w| w["text"].clone()).collect();
    for d in list(&domains["domains"]) { words.extend(list(&d["words"]).iter().map(|w| w["spellings"]["ar"]["text"].clone())); }
    for i in list(&read("assets/content/arab.json")["items"]) { words.extend(list(&i["examples"]).iter().map(|e| e["text"].clone())); }
    // And every word a scribble asks for, with those beside its gap: a word is
    // also asked for together with them, and put together from these files.
    for x in list(&read("assets/scribbles/ar.json")["sentences"]) {
      let (Some(text), Some(first)) = (x[2].as_str(), x[3].as_str()) else { continue };
      // The first missing word, then the others the same sentence can ask for.
      let mut asked = vec![(text.to_string(), first.to_string())];
      let full = text.replacen("{}", first, 1);
      for g in list(&x[17]) {
        let (Some(answer), nth) = (g[2].as_str(), g[3].as_u64().unwrap_or(0) as usize) else { continue };
        let Some((at, _)) = full.match_indices(answer).nth(nth) else { continue };
        asked.push((format!("{}{{}}{}", &full[..at], &full[at + answer.len()..]), answer.to_string()));
      }
      for (text, answer) in &asked {
        words.extend(answer.split(' ').filter(|t| t.chars().count() > 1).map(Value::from));
        let Some((before, after)) = text.split_once("{}") else { continue };
        let plain = |w: &&str| w.chars().count() > 1 && w.chars().all(|c| ('\u{621}'..='\u{652}').contains(&c));
        let end = |c: char| " .,!?:;…»”」)،؟؛".contains(c);
        words.extend(before.strip_suffix(' ').and_then(|b| b.rsplit(' ').next()).filter(plain).map(Value::from));
        words.extend(after.strip_prefix(' ').and_then(|a| a.split(end).next()).filter(plain).map(Value::from));
      }
    }
    let mut words: Vec<String> = words.iter().filter_map(|w| w.as_str()).filter(|w| !w.contains(' ')).map(String::from).collect();
    words.sort(); words.dedup();
    texts.extend(words);
    if !only.is_empty() { texts = only.clone(); }
    let forms = Value::Object(forms);
    let fits: Vec<(String, Fit)> = std::thread::scope(|s| {
        let hs: Vec<_> = texts.iter().map(|t| { let (face, forms, fixes) = (&face, &forms, &fixes); s.spawn(move || (t.clone(), fit(face, forms, fixes, t))) }).collect();
        hs.into_iter().map(|h| h.join().unwrap()).collect()
    });
    let out = format!("{root}/assets/refs/arab");
    let mut index = vec![];
    if only.is_empty() { let _ = std::fs::remove_dir_all(&out); std::fs::create_dir_all(&out).unwrap(); }
    let (upem, mut skipped) = (RES, 0);
    for (t, f) in &fits {
        if !f.problems.is_empty() { skipped += 1; println!("without demo  {t}  {}", f.problems.join("; ")); continue; }
        if !only.is_empty() { println!("ok  {t}  {} strokes", f.strokes.len()); continue; }
        let r = |v: f64| (v * 10000.0).round() / 10000.0;
        // The em box of the page's trace: centred on the advance, the
        // baseline 0.88 em below its top.
        let strokes: Vec<Value> = f.strokes.iter().map(|(_, s)| json!({"median": s.iter().map(|p| json!([r(0.5 + (p.0 - f.adv / 2.0) / upem), r(0.88 + p.1 / upem)])).collect::<Vec<_>>()})).collect();
        let name = t.chars().map(|c| format!("{:04x}", c as u32)).collect::<Vec<_>>().join("_");
        std::fs::write(format!("{out}/{name}.json"), json!({"glyph": t, "space": "em", "license": "GPL-3.0 (escriba)",
            "source": format!("escriba Arabic strokes, fitted to Amiri; order after: {}", f.sources.join(", ")), "strokes": strokes, "acceptedOrders": []}).to_string() + "\n").unwrap();
        index.push(t.clone());
    }
    index.sort(); index.dedup();
    if only.is_empty() { std::fs::write(format!("{out}/index.json"), json!({"glyphs": index}).to_string() + "\n").unwrap(); }
    if let Some(p) = sheet { preview(&p, &fits); }
    println!("{} texts, {} with a demo", fits.len(), fits.len() - skipped);
}
