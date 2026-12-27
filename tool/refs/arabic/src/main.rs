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
use serde_json::{Value, json};
use std::collections::{BTreeMap, HashMap, VecDeque};

/// Pixels per em.
const RES: f64 = 220.0;
/// Template step along the path, in px.
const STEP: f64 = 5.0;
type P = (f64, f64);

struct Outline { polys: Vec<Vec<P>>, cur: P, dx: f64, dy: f64, k: f64 }
impl Outline {
    fn at(&self, x: f32, y: f32) -> P { ((x as f64 + self.dx) * self.k, -(y as f64 + self.dy) * self.k) }
    fn push(&mut self, p: P) { self.polys.last_mut().unwrap().push(p); self.cur = p; }
}
impl ttf_parser::OutlineBuilder for Outline {
    fn move_to(&mut self, x: f32, y: f32) { let p = self.at(x, y); self.polys.push(vec![]); self.push(p); }
    fn line_to(&mut self, x: f32, y: f32) { let p = self.at(x, y); self.push(p); }
    fn quad_to(&mut self, x1: f32, y1: f32, x: f32, y: f32) {
        let (a, b, c) = (self.cur, self.at(x1, y1), self.at(x, y));
        for i in 1..=8 { let t = i as f64 / 8.0; let u = 1.0 - t;
            self.push((u * u * a.0 + 2.0 * u * t * b.0 + t * t * c.0, u * u * a.1 + 2.0 * u * t * b.1 + t * t * c.1)); }
    }
    fn curve_to(&mut self, x1: f32, y1: f32, x2: f32, y2: f32, x: f32, y: f32) {
        let (a, b, c, d) = (self.cur, self.at(x1, y1), self.at(x2, y2), self.at(x, y));
        for i in 1..=8 { let t = i as f64 / 8.0; let u = 1.0 - t;
            let f = |a: f64, b: f64, c: f64, d: f64| u * u * u * a + 3.0 * u * u * t * b + 3.0 * u * t * t * c + t * t * t * d;
            self.push((f(a.0, b.0, c.0, d.0), f(a.1, b.1, c.1, d.1))); }
    }
    fn close(&mut self) {}
}

/// A binary picture with its origin (px) in text space.
struct Mask { w: usize, h: usize, ox: f64, oy: f64, px: Vec<bool> }
impl Mask {
    fn draw(polys: &[Vec<P>], b: (f64, f64, f64, f64)) -> Mask {
        let (ox, oy) = (b.0.floor() - 4.0, b.1.floor() - 4.0);
        let (w, h) = ((b.2 - ox).ceil() as usize + 5, (b.3 - oy).ceil() as usize + 5);
        let mut px = vec![false; w * h];
        for y in 0..h {
            let yy = oy + y as f64 + 0.5;
            let mut xs: Vec<(f64, i32)> = vec![];
            for p in polys { for i in 0..p.len() {
                let (a, b) = (p[i], p[(i + 1) % p.len()]);
                if (a.1 <= yy) != (b.1 <= yy) { xs.push((a.0 + (yy - a.1) / (b.1 - a.1) * (b.0 - a.0), if b.1 > a.1 { 1 } else { -1 })); }
            } }
            xs.sort_by(|a, b| a.0.total_cmp(&b.0));
            let mut wind = 0;
            for i in 0..xs.len().saturating_sub(1) { wind += xs[i].1; if wind != 0 {
                for x in 0..w { let c = ox + x as f64 + 0.5; if c >= xs[i].0 && c < xs[i + 1].0 { px[y * w + x] = true; } }
            } }
        }
        Mask { w, h, ox, oy, px }
    }
    fn pos(&self, i: usize) -> P { (self.ox + (i % self.w) as f64 + 0.5, self.oy + (i / self.w) as f64 + 0.5) }
    fn around(&self, i: usize) -> impl Iterator<Item = usize> + '_ {
        let (x, y) = ((i % self.w) as i64, (i / self.w) as i64);
        (-1..=1).flat_map(move |dy| (-1..=1).map(move |dx| (dx, dy))).filter_map(move |(dx, dy)| {
            let (a, b) = (x + dx, y + dy);
            ((dx, dy) != (0, 0) && a >= 0 && b >= 0 && a < self.w as i64 && b < self.h as i64).then(|| b as usize * self.w + a as usize)
        })
    }
    fn parts(&self) -> Vec<Vec<usize>> {
        let mut seen = vec![false; self.px.len()];
        let mut out = vec![];
        for s in 0..self.px.len() { if self.px[s] && !seen[s] {
            let (mut q, mut c) = (VecDeque::from([s]), vec![]);
            seen[s] = true;
            while let Some(i) = q.pop_front() { c.push(i); for j in self.around(i) { if self.px[j] && !seen[j] { seen[j] = true; q.push_back(j); } } }
            if c.len() > 12 { out.push(c); }
        } }
        out
    }
    /// Zhang–Suen thinning of one part.
    fn thin(&self, part: &[usize]) -> Vec<usize> {
        let mut on = vec![false; self.px.len()];
        for &i in part { on[i] = true; }
        let w = self.w;
        loop {
            let mut changed = false;
            for pass in 0..2 {
                let mut del = vec![];
                for &i in part { if !on[i] { continue; }
                    let n = [i - w, i - w + 1, i + 1, i + w + 1, i + w, i + w - 1, i - 1, i - w - 1].map(|j| on[j]);
                    let b = n.iter().filter(|v| **v).count();
                    let a = (0..8).filter(|&k| !n[k] && n[(k + 1) % 8]).count();
                    let (p, q) = if pass == 0 { (!(n[0] && n[2] && n[4]), !(n[2] && n[4] && n[6])) } else { (!(n[0] && n[2] && n[6]), !(n[0] && n[4] && n[6])) };
                    if (2..=6).contains(&b) && a == 1 && p && q { del.push(i); }
                }
                for &i in &del { on[i] = false; }
                changed |= !del.is_empty();
            }
            if !changed { break; }
        }
        part.iter().copied().filter(|&i| on[i]).collect()
    }
}

fn dist(a: P, b: P) -> f64 { (a.0 - b.0).hypot(a.1 - b.1) }
fn bounds(ps: impl Iterator<Item = P>) -> (f64, f64, f64, f64) {
    ps.fold((f64::MAX, f64::MAX, f64::MIN, f64::MIN), |b, p| (b.0.min(p.0), b.1.min(p.1), b.2.max(p.0), b.3.max(p.1)))
}
fn resample(p: &[P], step: f64) -> Vec<P> {
    let mut out = vec![p[0]];
    for w in p.windows(2) { let n = (dist(w[0], w[1]) / step).ceil().max(1.0) as usize;
        for k in 1..=n { let t = k as f64 / n as f64; out.push((w[0].0 + t * (w[1].0 - w[0].0), w[0].1 + t * (w[1].1 - w[0].1))); } }
    out
}

/// Walks template [t] along the centreline [line]: each template point takes
/// a line pixel near it, and consecutive ones stay connected on the line and
/// move the way the template does.
fn walk(m: &Mask, line: &[usize], t: &[P]) -> Vec<P> {
    let index: HashMap<usize, usize> = line.iter().enumerate().map(|(k, &i)| (i, k)).collect();
    let pos: Vec<P> = line.iter().map(|&i| m.pos(i)).collect();
    let reach = 3 * STEP as usize;
    let near: Vec<Vec<(usize, f64)>> = (0..line.len()).map(|s| {
        let mut d: HashMap<usize, usize> = HashMap::from([(s, 0)]);
        let mut q = VecDeque::from([s]);
        while let Some(k) = q.pop_front() { let dk = d[&k]; if dk == reach { continue; }
            for j in m.around(line[k]) { if let Some(&n) = index.get(&j) { if !d.contains_key(&n) { d.insert(n, dk + 1); q.push_back(n); } } } }
        d.into_iter().map(|(k, v)| (k, v as f64)).collect()
    }).collect();
    let emit = |i: usize, k: usize| { let d = dist(t[i], pos[k]) / 14.0; d * d * if i == 0 || i + 1 == t.len() { 6.0 } else { 1.0 } };
    let mut cost: Vec<f64> = (0..line.len()).map(|k| emit(0, k)).collect();
    let mut back: Vec<Vec<usize>> = vec![];
    for i in 1..t.len() {
        let want = (t[i].0 - t[i - 1].0, t[i].1 - t[i - 1].1);
        let (mut c2, mut b2) = (vec![f64::MAX; line.len()], vec![0; line.len()]);
        for k in 0..line.len() { for &(n, _) in &near[k] {
            let mv = (pos[n].0 - pos[k].0, pos[n].1 - pos[k].1);
            let e = ((mv.0 - want.0).powi(2) + (mv.1 - want.1).powi(2)) / 16.0;
            let c = cost[k] + e;
            if c < c2[n] { c2[n] = c; b2[n] = k; }
        } }
        for k in 0..line.len() { if c2[k] < f64::MAX { c2[k] += emit(i, k); } }
        cost = c2;
        back.push(b2);
    }
    let mut k = (0..line.len()).min_by(|&a, &b| cost[a].total_cmp(&cost[b])).unwrap();
    let mut ks = vec![k];
    for b in back.iter().rev() { k = b[k]; ks.push(k); }
    ks.reverse();
    // Between two points, follow the line itself.
    let mut out = vec![pos[ks[0]]];
    for w in ks.windows(2) { if w[0] == w[1] { continue; }
        let mut from: HashMap<usize, usize> = HashMap::from([(w[0], w[0])]);
        let mut q = VecDeque::from([w[0]]);
        while let Some(k) = q.pop_front() { if k == w[1] { break; }
            for j in m.around(line[k]) { if let Some(&n) = index.get(&j) { if !from.contains_key(&n) { from.insert(n, k); q.push_back(n); } } } }
        let mut seg = vec![]; let mut k = w[1];
        while k != w[0] { seg.push(pos[k]); k = from[&k]; }
        out.extend(seg.into_iter().rev());
    }
    out
}

/// Drops the zigzag of the pixel grid, keeping both ends.
fn smooth(p: &[P]) -> Vec<P> {
    let mut p = resample(p, 2.0);
    for _ in 0..2 { let q = p.clone(); let n = p.len();
        for i in 1..n.saturating_sub(1) { let r = 3.min(i).min(n - 1 - i); let s = &q[i - r..=i + r];
            p[i] = (s.iter().map(|v| v.0).sum::<f64>() / s.len() as f64, s.iter().map(|v| v.1).sum::<f64>() / s.len() as f64); } }
    let mut out = vec![p[0]];
    let mut run = 0.0;
    for w in p.windows(2) { run += dist(w[0], w[1]); if run >= 0.03 * RES { out.push(w[1]); run = 0.0; } }
    if dist(*out.last().unwrap(), *p.last().unwrap()) > 0.5 { out.push(*p.last().unwrap()); }
    out
}

/// Runs a stroke's end on to the tip of the ink: thinning stops short of it.
fn to_tip(m: &Mask, line: &[usize], p: &mut Vec<P>) {
    let end = *p.last().unwrap();
    let Some(&i) = line.iter().find(|&&i| dist(m.pos(i), end) < 0.6) else { return };
    if m.around(i).filter(|j| line.contains(j)).count() > 1 { return; }
    let from = *p.iter().rev().find(|q| dist(**q, end) > 0.045 * RES).unwrap_or(&p[0]);
    let l = dist(from, end); if l < 1.0 { return; }
    let d = ((end.0 - from.0) / l, (end.1 - from.1) / l);
    let ink = |q: P| { let (x, y) = ((q.0 - m.ox) as i64, (q.1 - m.oy) as i64); x >= 0 && y >= 0 && x < m.w as i64 && y < m.h as i64 && m.px[y as usize * m.w + x as usize] };
    let mut n = 0.0;
    while n < 0.16 * RES && ink((end.0 + d.0 * (n + 1.0), end.1 + d.1 * (n + 1.0))) { n += 1.0; }
    n -= 0.02 * RES;
    if n > 1.0 { p.push((end.0 + d.0 * n, end.1 + d.1 * n)); }
}

/// The eyes of loops: centres of background the ink closes in.
fn eyes(m: &Mask) -> Vec<P> {
    let back = Mask { w: m.w, h: m.h, ox: m.ox, oy: m.oy, px: m.px.iter().map(|v| !v).collect() };
    let mut seen = vec![false; back.px.len()];
    let mut out = vec![];
    // Four-way neighbours: background must not slip through a diagonal.
    for s in 0..back.px.len() { if back.px[s] && !seen[s] {
        let (mut q, mut c, mut open) = (vec![s], vec![], false);
        seen[s] = true;
        while let Some(i) = q.pop() { c.push(back.pos(i));
            let (x, y) = (i % m.w, i / m.w);
            if x == 0 || y == 0 || x + 1 == m.w || y + 1 == m.h { open = true; continue; }
            for j in [i - 1, i + 1, i - m.w, i + m.w] { if back.px[j] && !seen[j] { seen[j] = true; q.push(j); } } }
        if !open && c.len() > 15 { let n = c.len() as f64; out.push((c.iter().map(|p| p.0).sum::<f64>() / n, c.iter().map(|p| p.1).sum::<f64>() / n)); }
    } }
    out
}

/// The furthest [path] turns round [eye] in one go, in degrees: clockwise on
/// the page (y runs down), then counter-clockwise.
fn turns(path: &[P], eye: P) -> (f64, f64) {
    let at = |p: &P| (p.1 - eye.1).atan2(p.0 - eye.0);
    let (mut sum, mut low, mut high, mut cw, mut ccw) = (0.0f64, 0.0f64, 0.0f64, 0.0f64, 0.0f64);
    for w in path.windows(2) {
        let mut d = at(&w[1]) - at(&w[0]);
        if d > std::f64::consts::PI { d -= std::f64::consts::TAU } else if d < -std::f64::consts::PI { d += std::f64::consts::TAU }
        sum += d; low = low.min(sum); high = high.max(sum); cw = cw.max(sum - low); ccw = ccw.max(high - sum);
    }
    (cw.to_degrees(), ccw.to_degrees())
}

struct Fit { strokes: Vec<(String, Vec<P>)>, mask: Mask, adv: f64, sources: Vec<String>, problems: Vec<String> }

const NEVER_FORWARD: &str = "اأإآدذرزوؤىة";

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
    let mut problems = vec![];
    let mut dots: Vec<(f64, f64, f64)> = dot_polys.iter().flat_map(|p| {
        let b = bounds(p.iter().copied());
        if size(p) < 0.17 * RES { return vec![((b.0 + b.2) / 2.0, (b.1 + b.3) / 2.0, size(p))]; }
        let mid = (b.0 + b.2) / 2.0;
        [true, false].map(|left| { let h = bounds(resample(p, 1.0).into_iter().filter(|q| (q.0 < mid) == left)); ((h.0 + h.2) / 2.0, (h.1 + h.3) / 2.0, h.2 - h.0) }).to_vec()
    }).collect();
    let mut bodies: Vec<(f64, Vec<usize>)> = mask.parts().into_iter().map(|p| (bounds(p.iter().map(|&i| mask.pos(i))).2, p)).collect();
    bodies.sort_by(|a, b| b.0.total_cmp(&a.0));
    // Letters and forms, piece by piece.
    let chars: Vec<(usize, char)> = text.char_indices().collect();
    let mut pieces: Vec<Vec<(usize, char)>> = vec![vec![]];
    for &(i, c) in &chars { pieces.last_mut().unwrap().push((i, c)); if NEVER_FORWARD.contains(c) { pieces.push(vec![]); } }
    pieces.retain(|p| !p.is_empty());
    if pieces.len() != bodies.len() { problems.push(format!("{} pieces, {} bodies drawn", pieces.len(), bodies.len())); }
    let (mut strokes, mut late, mut sources): (Vec<(String, Vec<P>)>, Vec<(String, Vec<P>)>, Vec<String>) = (vec![], vec![], vec![]);
    let (mut want_dots, mut rounds): (Vec<usize>, Vec<Vec<P>>) = (vec![], vec![]);
    for (piece, (_, part)) in pieces.iter().zip(&bodies) {
        let line = mask.thin(part);
        let (mut runs, mut lates): (Vec<Vec<P>>, Vec<Vec<P>>) = (vec![vec![]], vec![]);
        for (n, &(i, c)) in piece.iter().enumerate() {
            let form = match (n, piece.len()) { (_, 1) => "isolated", (0, _) => "initial", (n, l) if n + 1 == l => "final", _ => "medial" };
            let key = format!("{c}.{form}");
            let Some(f) = forms.get(&key) else { problems.push(format!("{key}: no order")); continue };
            let src: Vec<String> = f["sources"].as_array().unwrap().iter().map(|s| s.as_str().unwrap().to_string()).filter(|s| s != "background").collect();
            if src.len() < 2 || f["confidence"] == "low" { problems.push(format!("{key}: {} source(s), {}", src.len(), f["confidence"].as_str().unwrap())); }
            if let Some(why) = fixes["hold"].get(&key) { problems.push(format!("{key} held: {}", why.as_str().unwrap())); }
            for s in src { if !sources.contains(&s) { sources.push(s); } }
            // The letter's box: its own ink without dots.
            let polys = by_char.get(&i).cloned().unwrap_or_default();
            let own: Vec<P> = polys.iter().filter(|p| { let b = bounds(p.iter().copied()); (b.2 - b.0).max(b.3 - b.1) >= 0.17 * RES && !is_dot(p) }).flatten().copied().collect();
            if own.is_empty() { problems.push(format!("{key}: drawn inside a ligature")); continue; }
            let b = bounds(own.into_iter());
            let half = 0.035 * RES;
            let body = f["body"].as_str().unwrap();
            let fix = fixes.get(&key).or_else(|| fixes.get(format!("{body}.{form}")));
            // Dotted letters leave room for their dots in ductus.json: only
            // the body's own extent counts here.
            let e = match fix { Some(_) => (0.0, 0.0, 1.0, 1.0), None => bounds(f["strokes"].as_array().unwrap().iter().filter(|s| s["kind"] == "body" || s["kind"] == "late")
                .flat_map(|s| s["waypoints"].as_array().unwrap()).map(|w| (w[0].as_f64().unwrap(), w[1].as_f64().unwrap()))) };
            let place = |w: &Value| -> P { let (x, y) = ((w[0].as_f64().unwrap() - e.0) / (e.2 - e.0).max(0.2), (w[1].as_f64().unwrap() - e.1) / (e.3 - e.1).max(0.2));
                (b.0 + half + x * (b.2 - b.0 - 2.0 * half), b.1 + half + y * (b.3 - b.1 - 2.0 * half)) };
            let given: Vec<(String, Value)> = match fix {
                Some(Value::Array(a)) => a.iter().map(|s| (s["kind"].as_str().unwrap_or("body").to_string(), s["waypoints"].clone())).collect(),
                _ => f["strokes"].as_array().unwrap().iter().filter(|s| s["kind"] != "dot").map(|s| (s["kind"].as_str().unwrap().to_string(), s["waypoints"].clone())).collect(),
            };
            let mut first = true;
            for (kind, w) in given {
                let pts: Vec<P> = w.as_array().unwrap().iter().map(place).collect();
                if kind == "body" { if !first { runs.push(vec![]); } runs.last_mut().unwrap().extend(pts); first = false; } else { lates.push(pts); }
            }
            want_dots.push(f["strokes"].as_array().unwrap().iter().filter(|s| s["kind"] == "dot").count());
        }
        let mut covered: Vec<P> = vec![];
        for (kind, group) in [("body", runs), ("late", lates)] { for r in group { if r.len() < 2 { continue; }
            let t = resample(&r, STEP);
            let mut path = walk(&mask, &line, &t);
            to_tip(&mask, &line, &mut path); path.reverse(); to_tip(&mask, &line, &mut path); path.reverse();
            let off = t.iter().map(|p| path.iter().map(|q| dist(*p, *q)).fold(f64::MAX, f64::min)).fold(0.0, f64::max) / RES;
            if off > 0.16 { problems.push(format!("template {off:.2} em off the line")); }
            if kind == "body" { rounds.push(path.clone()); }
            covered.extend(path.iter());
            if kind == "body" { strokes.push((kind.into(), smooth(&path))); } else { late.push((kind.into(), smooth(&path))); }
        } }
        // Ink the path never visits (short spurs of the thinning aside).
        let gap = line.iter().map(|&i| covered.iter().map(|q| dist(mask.pos(i), *q)).fold(f64::MAX, f64::min)).fold(0.0, f64::max) / RES;
        if gap > 0.09 { problems.push(format!("ink {gap:.2} em from the path")); }
    }
    // Every loop has one path round it, clockwise: all sources agree on that
    // except for ه and one textbook on م.
    for e in eyes(&mask) {
        let (cw, ccw) = rounds.iter().map(|p| turns(p, e)).max_by(|a, b| a.0.max(a.1).total_cmp(&b.0.max(b.1))).unwrap_or_default();
        if std::env::var("LOOPS").is_ok() { println!("{text}  loop: {cw:.0}° clockwise, {ccw:.0}° counter-clockwise"); }
        if cw < 280.0 || ccw > 200.0 { problems.push(format!("loop goes {cw:.0}° clockwise, {ccw:.0}° back")); }
    }
    let wanted: usize = want_dots.iter().sum();
    if wanted != dots.len() { problems.push(format!("{wanted} dots expected, {} drawn", dots.len())); }
    strokes.extend(late);
    // Dots right to left, letter by letter; within three, the pair first.
    dots.sort_by(|a, b| b.0.total_cmp(&a.0));
    let mut groups: Vec<Vec<(f64, f64, f64)>> = vec![];
    for d in dots { match groups.last_mut() {
        Some(g) if g.iter().any(|e| dist((e.0, e.1), (d.0, d.1)) < 0.2 * RES) => g.push(d), _ => groups.push(vec![d]) } }
    for g in &mut groups { if g.len() == 3 { g.sort_by(|a, b| b.1.total_cmp(&a.1)); if g[1].0 > g[0].0 { g.swap(0, 1); } } }
    for d in groups.into_iter().flatten() { let r = d.2 * 0.18; strokes.push(("dot".into(), vec![(d.0 + r, d.1 - r), (d.0, d.1), (d.0 - r, d.1 + r)])); }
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
        let z = (360.0 / f.mask.w as f64).min(360.0 / f.mask.h as f64).min(1.6);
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
    let mut words: Vec<Value> = list(&domains["shortWords"]["ar"]).iter().map(|w| w["text"].clone()).collect();
    for d in list(&domains["domains"]) { words.extend(list(&d["words"]).iter().map(|w| w["spellings"]["ar"]["text"].clone())); }
    for i in list(&read("assets/content/arab.json")["items"]) { words.extend(list(&i["examples"]).iter().map(|e| e["text"].clone())); }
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
    index.sort();
    if only.is_empty() { std::fs::write(format!("{out}/index.json"), json!({"glyphs": index}).to_string() + "\n").unwrap(); }
    if let Some(p) = sheet { preview(&p, &fits); }
    println!("{} texts, {} with a demo", fits.len(), fits.len() - skipped);
}
