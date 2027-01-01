//! deva-words — composes the strokes of whole Hindi words into
//! assets/refs/deva_words/<codepoints>.json, for the stroke-order demo.
//!
//!   cargo run --release --bin deva-words -- <repo root> [--preview file.png]
//!
//! The font shapes the word. A letter brings its strokes from
//! assets/refs/deva without its own headline, a sign those of
//! tool/refs/print/deva-marks.json, syllable by syllable. The headline comes
//! last, once for the whole word (FSI 1965), lifted where a letter keeps its
//! top open (ध भ थ अ). A word with a letter or sign that is in neither file
//! gets no strokes. Run it after print-refs.
use arabic_refs::*;
use rustybuzz::{Face, UnicodeBuffer, ttf_parser};
use serde_json::{Value, json};
use std::collections::{BTreeMap, BTreeSet};

/// A glyph: strokes in font units, y down, and the parts of the headline.
#[derive(Clone, Default)]
struct Piece { strokes: Vec<Vec<P>>, tops: Vec<(f64, f64)>, letter: bool }

fn points(v: &Value) -> Vec<P> { v.as_array().unwrap().iter().map(|p| (p[0].as_f64().unwrap(), p[1].as_f64().unwrap())).collect() }

/// A smooth curve through [t] (Catmull-Rom).
fn curve(t: &[P]) -> Vec<P> {
    let at = |i: i64| t[i.clamp(0, t.len() as i64 - 1) as usize];
    let mut out = vec![t[0]];
    for i in 0..t.len() as i64 - 1 { let (a, b, c, d) = (at(i - 1), at(i), at(i + 1), at(i + 2));
        for k in 1..=6 { let u = k as f64 / 6.0;
            let f = |a: f64, b: f64, c: f64, d: f64| 0.5 * (2.0 * b + (c - a) * u + (2.0 * a - 5.0 * b + 4.0 * c - d) * u * u + (3.0 * b - a - 3.0 * c + d) * u * u * u);
            out.push((f(a.0, b.0, c.0, d.0), f(a.1, b.1, c.1, d.1))); } }
    out
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let root = args.first().expect("usage: deva-words <repo root> [--preview file.png]").clone();
    let read = |p: &str| -> Value { serde_json::from_str(&std::fs::read_to_string(format!("{root}/{p}")).unwrap()).unwrap() };
    let bytes = std::fs::read(format!("{root}/assets/fonts/script/NotoSansDevanagari-Regular.ttf")).unwrap();
    let face = Face::from_slice(&bytes, 0).unwrap();
    let top = -577.0; // The middle of the headline.

    let mut known: BTreeMap<u16, Piece> = BTreeMap::new();
    let mut letters: BTreeMap<String, u16> = BTreeMap::new();
    for g in read("assets/refs/deva/index.json")["glyphs"].as_array().unwrap() {
        let g = g.as_str().unwrap();
        let c = g.chars().next().unwrap();
        let id = face.glyph_index(c).unwrap();
        let half = face.glyph_hor_advance(id).unwrap() as f64 / 2.0;
        let mut piece = Piece { letter: true, ..Default::default() };
        for s in read(&format!("assets/refs/deva/{:04x}.json", c as u32))["strokes"].as_array().unwrap() {
            let s: Vec<P> = points(&s["median"]).iter().map(|p| ((p.0 - 0.5) * 1000.0 + half, (p.1 - 0.88) * 1000.0)).collect();
            if s.iter().all(|p| (p.1 - top).abs() < 15.0) { piece.tops.push((s[0].0, s.last().unwrap().0)); } else { piece.strokes.push(s); }
        }
        letters.insert(g.into(), id.0);
        known.insert(id.0, piece);
    }
    for (name, m) in read("tool/refs/print/deva-marks.json").as_object().unwrap() {
        if name == "about" { continue; }
        let id = (0..face.number_of_glyphs()).find(|&g| face.glyph_name(ttf_parser::GlyphId(g)) == Some(name) || format!("glyph{g:05}") == *name || name.strip_prefix("uni").is_some_and(|h| char::from_u32(u32::from_str_radix(h, 16).unwrap()).and_then(|c| face.glyph_index(c)) == Some(ttf_parser::GlyphId(g)))).unwrap();
        // द with a sign on its foot: the sign hides the end of its tail.
        let mut piece = m["letter"].as_str().map(|l| known[&letters[l]].clone()).unwrap_or_default();
        if piece.letter { piece.strokes[0].retain(|p| p.1 < 5.0); }
        for s in m["strokes"].as_array().unwrap() { let s: Vec<P> = points(s).iter().map(|p| (p.0, -p.1)).collect(); piece.strokes.push(if s.len() > 3 { curve(&s) } else { s }); }
        if let Some(h) = m["headline"].as_array() { piece.tops.push((h[0].as_f64().unwrap(), h[1].as_f64().unwrap())); }
        known.insert(id, piece);
    }

    let domains = read("assets/content/domains.json");
    let list = |v: &Value| v.as_array().cloned().unwrap_or_default();
    let mut words: BTreeSet<String> = Default::default();
    let mut add = |v: &Value| if let Some(t) = v.as_str() { if t.chars().count() > 1 { words.insert(t.into()); } };
    for w in list(&domains["shortWords"]["hi"]) { add(&w["text"]); }
    for d in list(&domains["domains"]) { for w in list(&d["words"]) { add(&w["spellings"]["hi"]["text"]); } }
    for i in list(&read("assets/content/deva-hi.json")["items"]) { for e in list(&i["examples"]) { add(&e["text"]); } }

    let out = format!("{root}/assets/refs/deva_words");
    let _ = std::fs::remove_dir_all(&out);
    std::fs::create_dir_all(&out).unwrap();
    let (mut index, mut sheet) = (vec![], vec![]);
    for w in &words {
        let mut buf = UnicodeBuffer::new();
        buf.push_str(w);
        buf.guess_segment_properties();
        let g = rustybuzz::shape(&face, &[], buf);
        let (mut pen, mut strokes, mut parts, mut tops, mut polys) = (0.0, vec![], vec![], Vec::<(f64, f64)>::new(), vec![]);
        let mut why = vec![];
        for (info, p) in g.glyph_infos().iter().zip(g.glyph_positions()) {
            let id = info.glyph_id as u16;
            let (dx, dy) = (pen + p.x_offset as f64, -p.y_offset as f64);
            let mut o = Outline { polys: vec![], cur: (0.0, 0.0), dx, dy: p.y_offset as f64, k: 1.0 };
            face.outline_glyph(ttf_parser::GlyphId(id), &mut o);
            polys.extend(o.polys);
            match known.get(&id) {
                None => why.push(w[info.cluster as usize..].chars().take(1).collect::<String>()),
                Some(k) => {
                    if k.letter { parts.push(strokes.len()); }
                    for s in &k.strokes { strokes.push(s.iter().map(|q| (q.0 + dx, q.1 + dy)).collect::<Vec<P>>()); }
                    for t in &k.tops { let t = (t.0 + dx, t.1 + dx); match tops.last_mut() { Some(l) if t.0 - l.1 < 115.0 => l.1 = l.1.max(t.1), _ => tops.push(t) } }
                }
            }
            pen += p.x_advance as f64;
        }
        if !why.is_empty() { println!("without demo  {w}  no strokes for {}", why.join(" ")); continue; }
        parts.push(strokes.len());
        for t in tops { strokes.push(vec![(t.0, top), ((t.0 + t.1) / 2.0, top), (t.1, top)]); }
        // Every stroke on the ink, and no ink without a stroke.
        let k = RES / 1000.0;
        let polys: Vec<Vec<P>> = polys.iter().map(|p| p.iter().map(|q| (q.0 * k, q.1 * k)).collect()).collect();
        let mask = Mask::draw(&polys, bounds(polys.iter().flatten().copied()));
        let path: Vec<P> = strokes.iter().flat_map(|s| resample(&s.iter().map(|q| (q.0 * k, q.1 * k)).collect::<Vec<_>>(), 2.0)).collect();
        let ink: Vec<P> = mask.parts().iter().flat_map(|p| mask.thin(p)).map(|i| mask.pos(i)).collect();
        let far = |a: &Vec<P>, b: &Vec<P>| a.iter().map(|p| b.iter().map(|q| dist(*p, *q)).fold(f64::MAX, f64::min)).fold(0.0, f64::max) / RES;
        let all: Vec<P> = (0..mask.px.len()).filter(|&i| mask.px[i]).map(|i| mask.pos(i)).collect();
        let (bare, off) = (far(&ink, &path), far(&path, &all));
        if bare > 0.105 || off > 0.015 { println!("without demo  {w}  ink {bare:.3} em from the strokes, strokes {off:.3} em from the ink"); continue; }
        let r = |v: f64| (v * 10000.0).round() / 10000.0;
        let done: Vec<Value> = strokes.iter().map(|s| json!({"median": s.iter().map(|p| json!([r(0.5 + (p.0 - pen / 2.0) / 1000.0), r(0.88 + p.1 / 1000.0)])).collect::<Vec<_>>()})).collect();
        let name = w.chars().map(|c| format!("{:04x}", c as u32)).collect::<Vec<_>>().join("_");
        let j = json!({"glyph": w, "space": "em", "license": "GPL-3.0 (escriba)", "sources": ["fsi-hindi", "mcgregor", "lambert", "snell-script"],
            "source": "escriba Devanagari word, composed on Noto Sans Devanagari; letters as assets/refs/deva, signs by general rule, one headline at the end: fsi-hindi",
            "evidence": "general rule", "parts": parts, "strokes": done, "acceptedOrders": []});
        std::fs::write(format!("{out}/{name}.json"), j.to_string() + "\n").unwrap();
        index.push(w.clone());
        sheet.push((polys, strokes));
    }
    std::fs::write(format!("{out}/index.json"), json!({"glyphs": index}).to_string() + "\n").unwrap();
    println!("{} words, {} with a demo", words.len(), index.len());
    if let Some(p) = args.iter().position(|a| a == "--preview") { preview(&args[p + 1], &sheet); }
}

/// A sheet to check by eye: grey ink, red-to-blue strokes, green pen-downs,
/// the headline in orange.
fn preview(path: &str, sheet: &[(Vec<Vec<P>>, Vec<Vec<P>>)]) {
    let (cw, ch, cols) = (400usize, 230usize, 6usize);
    let (w, h) = (cw * cols, ch * sheet.len().div_ceil(cols));
    let mut img = vec![255u8; w * h * 3];
    let mut dot = |x: f64, y: f64, r: f64, c: [u8; 3]| { for yy in (y - r) as i64..=(y + r) as i64 { for xx in (x - r) as i64..=(x + r) as i64 {
        if xx >= 0 && yy >= 0 && (xx as usize) < w && (yy as usize) < h && dist((xx as f64, yy as f64), (x, y)) <= r { let i = (yy as usize * w + xx as usize) * 3; img[i..i + 3].copy_from_slice(&c); } } } };
    for (n, (polys, strokes)) in sheet.iter().enumerate() {
        let (ox, oy) = (((n % cols) * cw) as f64, ((n / cols) * ch) as f64);
        let b = bounds(polys.iter().flatten().copied());
        let m = Mask::draw(polys, b);
        let z = (360.0 / (b.2 - b.0)).min(190.0 / (b.3 - b.1));
        let to = |p: P| (ox + 20.0 + (p.0 - b.0) * z, oy + 20.0 + (p.1 - b.1) * z);
        for i in 0..m.px.len() { if m.px[i] { let p = to(m.pos(i)); dot(p.0, p.1, 1.0, [205, 205, 205]); } }
        let k = RES / 1000.0;
        for s in strokes {
            let line: Vec<P> = resample(&s.iter().map(|q| (q.0 * k, q.1 * k)).collect::<Vec<_>>(), 0.5);
            let flat = s.iter().all(|p| (p.1 - s[0].1).abs() < 1.0) && s[0].1 < -500.0;
            for (i, p) in line.iter().enumerate() { let t = i as f64 / line.len() as f64; let q = to(*p); dot(q.0, q.1, 1.5, if flat { [240, 140, 0] } else { [(220.0 * (1.0 - t)) as u8, 30, (230.0 * t) as u8] }); }
            let q = to(line[0]); dot(q.0, q.1, 4.0, [0, 150, 60]);
        }
    }
    let mut e = png::Encoder::new(std::fs::File::create(path).unwrap(), w as u32, h as u32);
    e.set_color(png::ColorType::Rgb);
    e.write_header().unwrap().write_image_data(&img).unwrap();
}
