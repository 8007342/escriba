//! print-refs — writes the reference strokes of printed letters into
//! assets/refs/{latn,cyrl,deva}/<codepoint>.json, for the stroke-order demo.
//!
//!   cargo run --release --bin print-refs -- <repo root> [--preview folder] [--grid] [letter ...]
//!
//! Order and direction come from the two ductus.json files under
//! docs/research; only letters they mark ready are looked at. The path is
//! fitted to Noto Sans or Noto Sans Devanagari: walked along the centreline,
//! or, where a stroke is ruled ("straight"), drawn between its corners.
//! tool/refs/print/templates.json places the waypoints on these fonts and
//! says why a ready letter is held back.
use arabic_refs::*;
use rustybuzz::{Face, UnicodeBuffer, ttf_parser};
use serde_json::{Value, json};

struct Set { id: &'static str, name: &'static str, font: &'static str, family: &'static str, ductus: &'static str }
const SETS: [Set; 3] = [
    Set { id: "latn", name: "Latin", font: "NotoSans-Regular", family: "Noto Sans", ductus: "latin-cyrillic" },
    Set { id: "cyrl", name: "Cyrillic", font: "NotoSans-Regular", family: "Noto Sans", ductus: "latin-cyrillic" },
    Set { id: "deva", name: "Devanagari", font: "NotoSansDevanagari-Regular", family: "Noto Sans Devanagari", ductus: "hebrew-devanagari" },
];

struct Letter { glyph: String, sources: Vec<String>, borrowed: Option<String>, strokes: Value }
struct Fit { strokes: Vec<Vec<P>>, mask: Mask, inner: (f64, f64, f64, f64), adv: f64, problems: Vec<String> }

fn text(v: &Value) -> String { v.as_str().unwrap().to_string() }

/// The letters of [set] the research marks ready, in its order.
fn ready(set: &Set, ductus: &Value) -> Vec<Letter> {
    let all: Vec<&Value> = match &ductus["letters"] {
        Value::Object(m) => m.iter().filter(|(k, _)| k.starts_with(set.id)).map(|(_, v)| v).collect(),
        Value::Array(a) => a.iter().filter(|l| ('\u{900}'..'\u{980}').contains(&l["glyph"].as_str().unwrap().chars().next().unwrap())).collect(),
        _ => vec![],
    };
    all.into_iter().filter_map(|l| {
        let f = l["forms"].get("print").or(l["forms"].get("isolated"))?;
        (f["ready"] == true).then(|| Letter {
            glyph: text(&l["glyph"]),
            sources: f["sources"].as_array().unwrap().iter().map(text).collect(),
            borrowed: f["shape_twin"].as_str().map(|t| t.rsplit('.').next().unwrap().to_string()),
            strokes: f["strokes"].clone(),
        })
    }).collect()
}

fn outline(face: &Face, t: &str, size: f64) -> (Vec<Vec<P>>, f64) {
    let k = size / face.units_per_em() as f64;
    let mut buf = UnicodeBuffer::new();
    buf.push_str(t);
    buf.guess_segment_properties();
    let g = rustybuzz::shape(face, &[], buf);
    let (mut pen, mut all) = (0.0, vec![]);
    for (info, p) in g.glyph_infos().iter().zip(g.glyph_positions()) {
        let mut o = Outline { polys: vec![], cur: (0.0, 0.0), dx: pen + p.x_offset as f64, dy: p.y_offset as f64, k };
        face.outline_glyph(ttf_parser::GlyphId(info.glyph_id as u16), &mut o);
        all.extend(o.polys);
        pen += p.x_advance as f64;
    }
    (all, pen * k)
}

fn fit(face: &Face, glyph: &str, strokes: &Value) -> Fit {
    let (polys, adv) = outline(face, glyph, RES);
    let b = bounds(polys.iter().flatten().copied());
    let mask = Mask::draw(&polys, b);
    let lines: Vec<Vec<usize>> = mask.parts().iter().map(|p| mask.thin(p)).collect();
    // Waypoints are fractions of the box the pen's centre moves in.
    let half = 0.045 * RES;
    let inner = (b.0 + half, b.1 + half, b.2 - half, b.3 - half);
    let place = |w: &Value| -> P { (inner.0 + w[0].as_f64().unwrap() * (inner.2 - inner.0), inner.1 + w[1].as_f64().unwrap() * (inner.3 - inner.1)) };
    let ink = |q: P| { let (x, y) = ((q.0 - mask.ox) as i64, (q.1 - mask.oy) as i64); x >= 0 && y >= 0 && x < mask.w as i64 && y < mask.h as i64 && mask.px[y as usize * mask.w + x as usize] };
    let (mut out, mut problems, mut covered) = (vec![], vec![], vec![]);
    let strokes: Vec<&Value> = strokes.as_array().into_iter().flatten().filter(|s| s["waypoints"].as_array().is_some_and(|w| !w.is_empty())).collect();
    if strokes.is_empty() { return Fit { strokes: out, mask, inner, adv, problems: vec!["no waypoints placed on this font".into()] }; }
    for (n, s) in strokes.iter().enumerate() {
        let t: Vec<P> = s["waypoints"].as_array().unwrap().iter().map(place).collect();
        let line = lines.iter().min_by(|a, b| { let near = |l: &Vec<usize>| l.iter().map(|&i| dist(mask.pos(i), t[0])).fold(f64::MAX, f64::min); near(a).total_cmp(&near(b)) }).unwrap();
        if s["kind"] == "dot" {
            // A dot is a small press, down and a little to the right.
            let c = bounds(line.iter().map(|&i| mask.pos(i)));
            let (c, r) = (((c.0 + c.2) / 2.0, (c.1 + c.3) / 2.0), 0.012 * RES);
            covered.extend([c]);
            out.push(vec![(c.0 - r, c.1 - r), c, (c.0 + r, c.1 + r)]);
            continue;
        }
        let path = if s["straight"] == true || s["curve"] == true {
            let t = if s["curve"] == true { curve(&t) } else { t };
            let p = if s["curve"] == true { smooth(&t) } else { resample(&t, 0.05 * RES) };
            let off = resample(&t, 2.0).iter().filter(|q| !ink(**q)).count();
            if off > 0 { problems.push(format!("stroke {} leaves the ink", n + 1)); }
            covered.extend(resample(&t, 1.0));
            p
        } else {
            let t = resample(&t, STEP);
            let mut path = walk(&mask, line, &t);
            free_end(&mask, line, &mut path, &ink); path.reverse(); free_end(&mask, line, &mut path, &ink); path.reverse();
            if s["exact"] == true { path.insert(0, t[0]); path.push(*t.last().unwrap()); }
            let off = t.iter().map(|p| path.iter().map(|q| dist(*p, *q)).fold(f64::MAX, f64::min)).fold(0.0, f64::max) / RES;
            if off > 0.1 { problems.push(format!("stroke {}: waypoints {off:.2} em off the line", n + 1)); }
            covered.extend(path.iter());
            smooth(&path)
        };
        out.push(path);
    }
    let gap = lines.iter().flatten().map(|&i| covered.iter().map(|q| dist(mask.pos(i), *q)).fold(f64::MAX, f64::min)).fold(0.0, f64::max) / RES;
    // The corners of a slanted end are up to 0.1 em away.
    if gap > 0.105 { problems.push(format!("ink {gap:.2} em from the path")); }
    Fit { strokes: out, mask, inner, adv, problems }
}

/// A smooth curve through [t] (Catmull-Rom).
fn curve(t: &[P]) -> Vec<P> {
    let at = |i: i64| t[i.clamp(0, t.len() as i64 - 1) as usize];
    let mut out = vec![t[0]];
    for i in 0..t.len() as i64 - 1 { let (a, b, c, d) = (at(i - 1), at(i), at(i + 1), at(i + 2));
        for k in 1..=10 { let u = k as f64 / 10.0;
            let f = |a: f64, b: f64, c: f64, d: f64| 0.5 * (2.0 * b + (c - a) * u + (2.0 * a - 5.0 * b + 4.0 * c - d) * u * u + (3.0 * b - a - 3.0 * c + d) * u * u * u);
            out.push((f(a.0, b.0, c.0, d.0), f(a.1, b.1, c.1, d.1))); } }
    out
}

/// Ends a walked stroke at a free tip the way the pen does, half a pen
/// short of the edge: thinning bends into a corner or stops too early there.
fn free_end(m: &Mask, line: &[usize], p: &mut Vec<P>, ink: &dyn Fn(P) -> bool) {
    let end = *p.last().unwrap();
    let tip = line.iter().find(|&&i| dist(m.pos(i), end) < 0.6).is_some_and(|&i| m.around(i).filter(|j| line.contains(j)).count() <= 1);
    if !tip { return; }
    let whole = p.clone();
    while p.len() > 2 && dist(*p.last().unwrap(), end) < 0.05 * RES { p.pop(); }
    let end = *p.last().unwrap();
    let from = *p.iter().rev().find(|q| dist(**q, end) > 0.05 * RES).unwrap_or(&p[0]);
    let l = dist(from, end);
    if l < 0.02 * RES { *p = whole; return; }
    let d = ((end.0 - from.0) / l, (end.1 - from.1) / l);
    let mut n = 0.0;
    while n < 0.2 * RES && ink((end.0 + d.0 * (n + 1.0), end.1 + d.1 * (n + 1.0))) { n += 1.0; }
    n -= 0.04 * RES;
    if n > 1.0 { p.push((end.0 + d.0 * n, end.1 + d.1 * n)); }
}

/// A sheet to check by eye: grey letter, red-to-blue strokes with arrows,
/// green pen-downs with the stroke's number, a red corner for "no demo".
fn preview(path: &str, digits: &Face, fits: &[(String, Fit)], grid: bool) {
    let (cell, cols) = (420usize, 5usize);
    let (w, h) = (cell * cols, cell * fits.len().div_ceil(cols));
    let mut img = vec![255u8; w * h * 3];
    let mut dot = |x: f64, y: f64, r: f64, c: [u8; 3]| { for yy in (y - r) as i64..=(y + r) as i64 { for xx in (x - r) as i64..=(x + r) as i64 {
        if xx >= 0 && yy >= 0 && (xx as usize) < w && (yy as usize) < h && dist((xx as f64, yy as f64), (x, y)) <= r { let i = (yy as usize * w + xx as usize) * 3; img[i..i + 3].copy_from_slice(&c); } } } };
    for (n, (_, f)) in fits.iter().enumerate() {
        let (ox, oy) = (((n % cols) * cell) as f64, ((n / cols) * cell) as f64);
        let room = cell as f64 - 60.0;
        let z = (room / f.mask.w as f64).min(room / f.mask.h as f64);
        let to = |p: P| (ox + 30.0 + (p.0 - f.mask.ox) * z, oy + 30.0 + (p.1 - f.mask.oy) * z);
        for i in 0..f.mask.px.len() { if f.mask.px[i] { let p = to(f.mask.pos(i)); dot(p.0, p.1, z * 0.8, [210, 210, 210]); } }
        if grid { for i in 0..=10 { let t = i as f64 / 10.0; let c = if i % 5 == 0 { [90, 160, 90] } else { [170, 215, 170] }; let b = f.inner;
            for q in 0..=300 { let q = q as f64 / 300.0;
                let p = to((b.0 + t * (b.2 - b.0), b.1 + q * (b.3 - b.1))); dot(p.0, p.1, 0.5, c);
                let p = to((b.0 + q * (b.2 - b.0), b.1 + t * (b.3 - b.1))); dot(p.0, p.1, 0.5, c); } } }
        let mut starts: Vec<P> = vec![];
        for (k, s) in f.strokes.iter().enumerate() {
            let r: Vec<P> = resample(s, 0.5).into_iter().map(to).collect();
            let ink = |i: usize| { let t = i as f64 / r.len() as f64; [(220.0 * (1.0 - t)) as u8, 30, (230.0 * t) as u8] };
            for (i, p) in r.iter().enumerate() { dot(p.0, p.1, 2.0, ink(i)); }
            let long: f64 = r.windows(2).map(|w| dist(w[0], w[1])).sum();
            let marks = if long > 60.0 { ((long / 130.0).ceil() as usize).max(1) } else { 0 };
            for m in 1..=marks { let i = r.len() * m / marks - 1; let j = i.saturating_sub(12);
                let a = (r[i].1 - r[j].1).atan2(r[i].0 - r[j].0);
                for side in [2.6, -2.6] { for q in 0..14 { let q = q as f64; dot(r[i].0 + q * (a + side).cos(), r[i].1 + q * (a + side).sin(), 1.6, ink(i)); } } }
            dot(r[0].0, r[0].1, 6.0, [0, 150, 60]);
            // Two strokes from one point: the second number goes to the right.
            let left = if starts.iter().any(|q| dist(*q, r[0]) < 20.0) { -8.0 } else { 26.0 };
            starts.push(r[0]);
            let (d, _) = outline(digits, &(k + 1).to_string(), 34.0);
            let m = Mask::draw(&d, bounds(d.iter().flatten().copied()));
            for i in 0..m.px.len() { if m.px[i] { let p = m.pos(i); dot((r[0].0 - left).max(ox + 2.0) + p.0, (r[0].1 - 4.0).max(oy + 26.0) + p.1, 0.9, [0, 110, 40]); } }
        }
        if !f.problems.is_empty() { for i in 0..30 { dot(ox + 12.0 + i as f64, oy + 8.0, 5.0, [255, 0, 0]); } }
    }
    let mut e = png::Encoder::new(std::fs::File::create(path).unwrap(), w as u32, h as u32);
    e.set_color(png::ColorType::Rgb);
    e.write_header().unwrap().write_image_data(&img).unwrap();
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let root = args.first().expect("usage: print-refs <repo root> [--preview folder] [--grid] [letter ...]").clone();
    let folder = args.iter().position(|a| a == "--preview").map(|i| args[i + 1].clone());
    let grid = args.iter().any(|a| a == "--grid");
    let only: Vec<&String> = args[1..].iter().filter(|a| !a.starts_with("--") && Some(*a) != folder.as_ref()).collect();
    let read = |p: &str| -> Value { serde_json::from_str(&std::fs::read_to_string(format!("{root}/{p}")).unwrap()).unwrap() };
    let templates = read("tool/refs/print/templates.json");
    let font = |name: &str| std::fs::read(format!("{root}/assets/fonts/script/{name}.ttf")).unwrap();
    let sans = font("NotoSans-Regular");
    let digits = Face::from_slice(&sans, 0).unwrap();
    for set in &SETS {
        let bytes = font(set.font);
        let face = Face::from_slice(&bytes, 0).unwrap();
        let placed = &templates[set.id];
        let mut letters = ready(set, &read(&format!("docs/research/{}-stroke-order/ductus.json", set.ductus)));
        if !only.is_empty() { letters.retain(|l| only.contains(&&l.glyph)); }
        let fits: Vec<(String, Fit)> = std::thread::scope(|s| {
            let hs: Vec<_> = letters.iter().map(|l| { let face = &face; s.spawn(move || {
                let mut f = fit(face, &l.glyph, placed.get(&l.glyph).unwrap_or(&l.strokes));
                if let Some(why) = placed["hold"].get(&l.glyph) { f.problems.insert(0, format!("held: {}", text(why))); }
                (l.glyph.clone(), f)
            }) }).collect();
            hs.into_iter().map(|h| h.join().unwrap()).collect()
        });
        if let Some(p) = &folder { if !fits.is_empty() { for (i, part) in fits.chunks(15).enumerate() { preview(&format!("{p}/{}-{}.png", set.id, i + 1), &digits, part, grid); } } }
        let out = format!("{root}/assets/refs/{}", set.id);
        if only.is_empty() { let _ = std::fs::remove_dir_all(&out); std::fs::create_dir_all(&out).unwrap(); }
        let mut index = vec![];
        for (l, (_, f)) in letters.iter().zip(&fits) {
            if !f.problems.is_empty() { println!("without demo  {}  {}  {}", set.id, l.glyph, f.problems.join("; ")); continue; }
            index.push(l.glyph.clone());
            if !only.is_empty() { continue; }
            let r = |v: f64| (v * 10000.0).round() / 10000.0;
            // The em box of the page's trace: centred on the advance, the
            // baseline 0.88 em below its top.
            let strokes: Vec<Value> = f.strokes.iter().map(|s| json!({"median": s.iter().map(|p| json!([r(0.5 + (p.0 - f.adv / 2.0) / RES), r(0.88 + p.1 / RES)])).collect::<Vec<_>>()})).collect();
            let from = l.borrowed.as_ref().map(|t| format!(" (order borrowed from Latin {t}, the same shape)")).unwrap_or_default();
            let mut j = json!({"glyph": l.glyph, "space": "em", "license": "GPL-3.0 (escriba)", "sources": l.sources,
                "source": format!("escriba {} strokes, fitted to {}; order after: {}{from}", set.name, set.family, l.sources.join(", ")), "strokes": strokes, "acceptedOrders": []});
            if let Some(t) = &l.borrowed { j["borrowedFrom"] = json!({"script": "latn", "glyph": t}); }
            let name = l.glyph.chars().map(|c| format!("{:04x}", c as u32)).collect::<Vec<_>>().join("_");
            std::fs::write(format!("{out}/{name}.json"), j.to_string() + "\n").unwrap();
        }
        index.sort();
        if only.is_empty() { std::fs::write(format!("{out}/index.json"), json!({"glyphs": index}).to_string() + "\n").unwrap(); }
        println!("{}: {} ready, {} with a demo", set.id, letters.len(), index.len());
    }
}
