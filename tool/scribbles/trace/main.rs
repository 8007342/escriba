// Cuts a sheet of nine doodles into single drawings and traces each as pen
// strokes: the ink is thinned to one pixel and followed, and what is thicker
// than a pen line (an eye, a nose) becomes a filled shape.
//
//   rustc -O -o build/trace tool/scribbles/trace/main.rs
//   magick sheet.png -channel R -separate -depth 8 pgm:- | build/trace OUT/PREFIX
//
// Writes PREFIX.<cell 1-9>.svg, on a grid of 250 for the longer side. The red
// channel holds blue ink and drops pale fills. No crates, so nothing to fetch.
use std::io::Read;

type P = (f64, f64);

struct Mask { w: usize, h: usize, on: Vec<bool> }
impl Mask {
    fn at(&self, x: i64, y: i64) -> bool {
        x >= 0 && y >= 0 && (x as usize) < self.w && (y as usize) < self.h && self.on[y as usize * self.w + x as usize]
    }
}

fn main() {
    let prefix = std::env::args().nth(1).expect("where to");
    let cells: usize = std::env::args().nth(2).map(|s| s.parse().unwrap()).unwrap_or(3);
    let mut raw = Vec::new();
    std::io::stdin().read_to_end(&mut raw).unwrap();
    // P5 header
    let (mut at, mut nums) = (2, vec![]);
    while nums.len() < 3 {
        while raw[at].is_ascii_whitespace() { at += 1 }
        let s = at;
        while !raw[at].is_ascii_whitespace() { at += 1 }
        nums.push(std::str::from_utf8(&raw[s..at]).unwrap().parse::<usize>().unwrap());
    }
    let (w, h, px) = (nums[0], nums[1], &raw[at + 1..]);
    let ink = Mask { w, h, on: (0..w * h).map(|i| px[i] < 165).collect() };
    // Pieces of ink, each to the cell its middle lies in.
    let mut label = vec![0usize; w * h];
    let mut owner = vec![usize::MAX];
    for s in 0..w * h {
        if !ink.on[s] || label[s] != 0 { continue }
        let id = owner.len();
        let (mut stack, mut n, mut x0, mut x1, mut y0, mut y1) = (vec![s], 0, w, 0, h, 0);
        label[s] = id;
        while let Some(i) = stack.pop() {
            n += 1;
            let (x, y) = (i % w, i / w);
            x0 = x0.min(x); x1 = x1.max(x); y0 = y0.min(y); y1 = y1.max(y);
            for dy in -2i64..=2 { for dx in -2i64..=2 {
                let (u, v) = (x as i64 + dx, y as i64 + dy);
                if ink.at(u, v) {
                    let j = v as usize * w + u as usize;
                    if label[j] == 0 { label[j] = id; stack.push(j) }
                }
            } }
        }
        let edge = x0 == 0 || y0 == 0 || x1 == w - 1 || y1 == h - 1;
        let c = ((y0 + y1) / 2 * cells / h) * cells + (x0 + x1) / 2 * cells / w;
        owner.push(if n < 7 || edge && n < 200 { usize::MAX } else { c });
    }
    for c in 0..cells * cells {
        let mine: Vec<usize> = (0..w * h).filter(|&i| label[i] != 0 && owner[label[i]] == c).collect();
        if mine.len() < 60 { continue }
        let x0 = mine.iter().map(|i| i % w).min().unwrap();
        let x1 = mine.iter().map(|i| i % w).max().unwrap();
        let y0 = mine.iter().map(|i| i / w).min().unwrap();
        let y1 = mine.iter().map(|i| i / w).max().unwrap();
        // Three times larger, so that the thinned line is smooth.
        const K: usize = 3;
        let m = 3;
        let (cw, ch) = ((x1 - x0 + 1 + 2 * m) * K, (y1 - y0 + 1 + 2 * m) * K);
        let g = |x: i64, y: i64| -> f64 {
            let (u, v) = (x + x0 as i64 - m as i64, y + y0 as i64 - m as i64);
            if u < 0 || v < 0 || u >= w as i64 || v >= h as i64 { return 255.0 }
            let i = v as usize * w + u as usize;
            if label[i] != 0 && owner[label[i]] != c { 255.0 } else { px[i] as f64 }
        };
        let mut big = Mask { w: cw, h: ch, on: vec![false; cw * ch] };
        for y in 0..ch { for x in 0..cw {
            let (fx, fy) = ((x as f64 + 0.5) / K as f64 - 0.5, (y as f64 + 0.5) / K as f64 - 0.5);
            let (ix, iy) = (fx.floor(), fy.floor());
            let (tx, ty) = (fx - ix, fy - iy);
            let (ix, iy) = (ix as i64, iy as i64);
            let v = (g(ix, iy) * (1.0 - tx) + g(ix + 1, iy) * tx) * (1.0 - ty) + (g(ix, iy + 1) * (1.0 - tx) + g(ix + 1, iy + 1) * tx) * ty;
            big.on[y * cw + x] = v < 165.0;
        } }
        fill_pinholes(&mut big, 40);
        let svg = trace(&big);
        if let Some(s) = svg { std::fs::write(format!("{prefix}.{}.svg", c + 1), s).unwrap() }
    }
}

/// White specks inside a line, which thinning would draw rings around.
fn fill_pinholes(m: &mut Mask, most: usize) {
    let mut seen = vec![false; m.w * m.h];
    for s in 0..m.w * m.h {
        if m.on[s] || seen[s] { continue }
        let (mut stack, mut all) = (vec![s], vec![]);
        seen[s] = true;
        while let Some(i) = stack.pop() {
            all.push(i);
            let (x, y) = (i % m.w, i / m.w);
            let mut go = |j: usize| if !m.on[j] && !seen[j] { seen[j] = true; stack.push(j) };
            if x > 0 { go(i - 1) }
            if x + 1 < m.w { go(i + 1) }
            if y > 0 { go(i - m.w) }
            if y + 1 < m.h { go(i + m.w) }
        }
        if all.len() <= most { for i in all { m.on[i] = true } }
    }
}

/// How far each inked pixel is from the paper (3-4 chamfer, over 3).
fn depth(m: &Mask) -> Vec<f64> {
    let mut d: Vec<f64> = m.on.iter().map(|&o| if o { 1e9 } else { 0.0 }).collect();
    let (w, h) = (m.w as i64, m.h as i64);
    for pass in 0..2 {
        for q in 0..w * h {
            let i = if pass == 0 { q } else { w * h - 1 - q };
            let (x, y, s) = (i % w, i / w, if pass == 0 { -1 } else { 1 });
            if d[i as usize] == 0.0 { continue }
            for (dx, dy, c) in [(s, 0, 1.0), (0, s, 1.0), (s, s, 1.3334), (-s, s, 1.3334)] {
                let (u, v) = (x + dx, y + dy);
                let o = if u < 0 || v < 0 || u >= w || v >= h { 0.0 } else { d[(v * w + u) as usize] };
                d[i as usize] = d[i as usize].min(o + c);
            }
        }
    }
    d
}

const AROUND: [(i64, i64); 8] = [(0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1)];

fn thin(m: &mut Mask) {
    let mut live: Vec<usize> = (0..m.on.len()).filter(|&i| m.on[i]).collect();
    loop {
        let before = live.len();
        for step in 0..2 {
            let off: Vec<usize> = live.iter().cloned().filter(|&i| {
                let (x, y) = ((i % m.w) as i64, (i / m.w) as i64);
                let n: [bool; 8] = std::array::from_fn(|k| m.at(x + AROUND[k].0, y + AROUND[k].1));
                let b = n.iter().filter(|v| **v).count();
                let a = (0..8).filter(|&i| !n[i] && n[(i + 1) % 8]).count();
                let (p2, p4, p6, p8) = (n[0], n[2], n[4], n[6]);
                let ok = if step == 0 { !(p2 && p4 && p6) && !(p4 && p6 && p8) } else { !(p2 && p4 && p8) && !(p2 && p6 && p8) };
                (2..=6).contains(&b) && a == 1 && ok
            }).collect();
            for i in off { m.on[i] = false }
            live.retain(|&i| m.on[i]);
        }
        if live.len() == before { break }
    }
}

fn trace(m: &Mask) -> Option<String> {
    let d = depth(m);
    let mut line = Mask { w: m.w, h: m.h, on: m.on.clone() };
    thin(&mut line);
    let mut widths: Vec<f64> = (0..d.len()).filter(|&i| line.on[i]).map(|i| d[i]).collect();
    if widths.len() < 20 { return None }
    widths.sort_by(|a, b| a.partial_cmp(b).unwrap());
    let half = widths[widths.len() * 2 / 5]; // half a pen's width
    // Blobs: what a disc clearly larger than the pen fits into.
    let big = half * 2.1 + 1.5;
    let mut blob = vec![false; d.len()];
    for i in 0..d.len() {
        if d[i] < big { continue }
        let (x, y, r) = ((i % m.w) as i64, (i / m.w) as i64, d[i]);
        let n = r as i64;
        for v in -n..=n { for u in -n..=n {
            if (u * u + v * v) as f64 <= r * r && m.at(x + u, y + v) { blob[((y + v) * m.w as i64 + x + u) as usize] = true }
        } }
    }
    for i in 0..d.len() { if blob[i] { line.on[i] = false } }
    let blobs = Mask { w: m.w, h: m.h, on: blob };
    let mut shapes: Vec<Vec<P>> = contours(&blobs);
    let mut strokes = follow(&line, half);
    shapes.retain(|s| s.len() > 8);
    for s in strokes.iter_mut() { *s = smooth(s, (half * 0.9) as usize + 1) }
    // The box around it, with half a pen at each side.
    let all = strokes.iter().flatten().chain(shapes.iter().flatten());
    let (mut x0, mut y0, mut x1, mut y1) = (1e9f64, 1e9f64, -1e9f64, -1e9f64);
    for p in all { x0 = x0.min(p.0); y0 = y0.min(p.1); x1 = x1.max(p.0); y1 = y1.max(p.1) }
    if x1 <= x0 || y1 <= y0 { return None }
    let (x0, y0, x1, y1) = (x0 - half, y0 - half, x1 + half, y1 + half);
    let k = 250.0 / (x1 - x0).max(y1 - y0);
    let put = |p: P| (((p.0 - x0) * k).round() as i64, ((p.1 - y0) * k).round() as i64);
    let mut lines = String::new();
    for s in &strokes {
        let closed = s.len() > 6 && dist(s[0], s[s.len() - 1]) < half * 2.0;
        lines += &curve(&simple(s, 0.9 / k), closed, &put);
    }
    let mut out = format!("<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 {} {}\">", ((x1 - x0) * k).round(), ((y1 - y0) * k).round());
    if !lines.is_empty() {
        out += &format!("<path fill=\"none\" stroke=\"currentColor\" stroke-width=\"{}\" d=\"{}\"/>", (half * 2.0 * k).round().max(2.0), lines.trim())
    }
    let fills: String = shapes.iter().map(|s| curve(&simple(&smooth(s, 3), 0.9 / k), true, &put)).collect();
    if !fills.is_empty() { out += &format!("<path fill=\"currentColor\" fill-rule=\"evenodd\" d=\"{}\"/>", fills.trim()) }
    Some(out + "</svg>\n")
}

fn dist(a: P, b: P) -> f64 { (a.0 - b.0).hypot(a.1 - b.1) }

/// The outlines of a mask, holes included.
fn contours(m: &Mask) -> Vec<Vec<P>> {
    // Edges between ink and paper, ink at the right hand, joined end to end.
    let mut next = std::collections::HashMap::new();
    for y in 0..=m.h as i64 { for x in 0..=m.w as i64 {
        let (here, up, left) = (m.at(x, y), m.at(x, y - 1), m.at(x - 1, y));
        if here && !up { next.entry((x, y)).or_insert_with(Vec::new).push((x + 1, y)) }
        if !here && up { next.entry((x + 1, y)).or_insert_with(Vec::new).push((x, y)) }
        if here && !left { next.entry((x, y + 1)).or_insert_with(Vec::new).push((x, y)) }
        if !here && left { next.entry((x, y)).or_insert_with(Vec::new).push((x, y + 1)) }
    } }
    let mut out = vec![];
    let mut keys: Vec<_> = next.keys().cloned().collect();
    keys.sort();
    for s in keys {
        while let Some(mut q) = next.get_mut(&s).and_then(|l| l.pop()) {
            let mut c = vec![(s.0 as f64, s.1 as f64)];
            while q != s {
                c.push((q.0 as f64, q.1 as f64));
                match next.get_mut(&q).and_then(|l| l.pop()) { Some(n) => q = n, None => break }
            }
            out.push(c);
        }
    }
    out
}

/// The thinned line as strokes, going straight on where lines cross.
fn follow(m: &Mask, half: f64) -> Vec<Vec<P>> {
    let w = m.w as i64;
    let near = |i: i64| -> Vec<i64> {
        let (x, y) = (i % w, i / w);
        let side: Vec<i64> = [(0, -1), (1, 0), (0, 1), (-1, 0)].iter().filter(|(a, b)| m.at(x + a, y + b)).map(|(a, b)| i + a + b * w).collect();
        let mut all = side.clone();
        for (a, b) in [(1, -1), (1, 1), (-1, 1), (-1, -1)] {
            // A corner step counts only where no side step leads there.
            if m.at(x + a, y + b) && !m.at(x + a, y) && !m.at(x, y + b) { all.push(i + a + b * w) }
        }
        all
    };
    let on: Vec<i64> = (0..m.on.len() as i64).filter(|&i| m.on[i as usize]).collect();
    let mut node = vec![0usize; m.on.len()]; // the junction it belongs to
    let mut spots: Vec<(P, f64)> = vec![((0.0, 0.0), 0.0)];
    for &s in &on {
        if node[s as usize] != 0 || near(s).len() == 2 { continue }
        let id = spots.len();
        let (mut stack, mut sum, mut n) = (vec![s], (0.0, 0.0), 0.0);
        node[s as usize] = id;
        while let Some(i) = stack.pop() {
            sum = (sum.0 + (i % w) as f64, sum.1 + (i / w) as f64);
            n += 1.0;
            for j in near(i) { if node[j as usize] == 0 && near(j).len() != 2 { node[j as usize] = id; stack.push(j) } }
        }
        spots.push(((sum.0 / n, sum.1 / n), n));
    }
    // The paths between junctions.
    let mut used = std::collections::HashSet::new();
    let mut seen = vec![false; m.on.len()];
    let mut edges: Vec<(usize, usize, Vec<P>)> = vec![];
    let pt = |i: i64| ((i % w) as f64, (i / w) as f64);
    for &s in on.iter().filter(|&&i| node[i as usize] != 0) {
        for f in near(s) {
            if node[f as usize] == node[s as usize] || used.contains(&(s, f)) { continue }
            let (mut a, mut b) = (s, f);
            let mut path = vec![spots[node[s as usize]].0];
            loop {
                used.insert((a, b));
                if node[b as usize] != 0 {
                    used.insert((b, a));
                    path.push(spots[node[b as usize]].0);
                    break;
                }
                seen[b as usize] = true;
                path.push(pt(b));
                match near(b).into_iter().find(|&j| j != a) { Some(j) => { a = b; b = j } None => break }
            }
            edges.push((node[s as usize], if node[b as usize] != 0 { node[b as usize] } else { usize::MAX }, path));
        }
    }
    // Rings without a junction.
    for &s in &on {
        if seen[s as usize] || node[s as usize] != 0 { continue }
        let (mut path, mut a, mut b) = (vec![pt(s)], s, s);
        loop {
            seen[b as usize] = true;
            match near(b).into_iter().find(|&j| j != a && !seen[j as usize]) { Some(j) => { a = b; b = j; path.push(pt(j)) } None => break }
        }
        if path.len() > 6 { path.push(pt(s)); edges.push((usize::MAX, usize::MAX, path)) }
    }
    // Short whiskers that thinning leaves at a bend.
    let mut degree = vec![0; spots.len()];
    for e in &edges { for n in [e.0, e.1] { if n != usize::MAX { degree[n] += 1 } } }
    let len = |p: &Vec<P>| p.windows(2).map(|q| dist(q[0], q[1])).sum::<f64>();
    edges.retain(|e| {
        let loose = |n: usize| n == usize::MAX || degree[n] <= 1;
        let whisker = e.0 != e.1 && (loose(e.0) != loose(e.1)) && len(&e.2) < half * 2.4;
        !whisker
    });
    // At each junction the two that go straightest on become one stroke.
    let mut alive: Vec<Option<(usize, usize, Vec<P>)>> = edges.into_iter().map(Some).collect();
    for n in 1..spots.len() {
        loop {
            let mut best: Option<(f64, usize, bool, usize, bool)> = None;
            let mut ends = vec![];
            for (i, e) in alive.iter().enumerate() {
                if let Some((a, b, p)) = e {
                    let reach = (half * 3.0) as usize + 2;
                    let dir = |p: &Vec<P>, back: bool| { let l = p.len(); let (f, t) = if back { (p[l - 1], p[l - 1 - reach.min(l - 1)]) } else { (p[0], p[reach.min(l - 1)]) }; let d = dist(f, t).max(1e-6); ((t.0 - f.0) / d, (t.1 - f.1) / d) };
                    if *a == n { ends.push((i, false, dir(p, false))) }
                    if *b == n { ends.push((i, true, dir(p, true))) }
                }
            }
            for x in 0..ends.len() { for y in x + 1..ends.len() {
                if ends[x].0 == ends[y].0 { continue }
                let dot = (ends[x].2).0 * (ends[y].2).0 + (ends[x].2).1 * (ends[y].2).1;
                let limit = if ends.len() == 2 { 0.9 } else { -0.35 };
                if dot < limit && best.map_or(true, |b| dot < b.0) { best = Some((dot, ends[x].0, ends[x].1, ends[y].0, ends[y].1)) }
            } }
            let Some((_, i, iend, j, jend)) = best else { break };
            let (a, b) = (alive[i].take().unwrap(), alive[j].take().unwrap());
            let (mut p, from) = if iend { (a.2, a.0) } else { (a.2.into_iter().rev().collect::<Vec<_>>(), a.1) };
            let (q, to): (Vec<P>, usize) = if jend { (b.2.into_iter().rev().collect(), b.0) } else { (b.2, b.1) };
            p.extend(q.into_iter().skip(1));
            alive[i] = Some((from, to, p));
        }
    }
    // An eye is often a dot: nothing is left of it but its middle.
    let dot = |p: P| vec![(p.0 - 0.5, p.1), (p.0 + 0.5, p.1)];
    let mut out: Vec<Vec<P>> = (1..spots.len()).filter(|&n| degree[n] == 0).map(|n| dot(spots[n].0)).collect();
    for (a, b, p) in alive.into_iter().flatten() {
        let alone = |n: usize| n == usize::MAX || degree[n] <= 1;
        if len(&p) > half * 1.2 { out.push(p) } else if alone(a) && alone(b) { out.push(dot(p[p.len() / 2])) }
    }
    out
}

fn smooth(p: &[P], n: usize) -> Vec<P> {
    let closed = p.len() > 8 && dist(p[0], p[p.len() - 1]) < 2.0;
    let mut q = p.to_vec();
    for _ in 0..2 {
        let o = q.clone();
        let l = o.len() as i64;
        for i in 0..l {
            let r = if closed { n as i64 } else { (n as i64).min(i).min(l - 1 - i) };
            let (mut x, mut y, mut c) = (0.0, 0.0, 0.0);
            for j in i - r..=i + r { let v = o[(((j % l) + l) % l) as usize]; x += v.0; y += v.1; c += 1.0 }
            q[i as usize] = (x / c, y / c);
        }
    }
    q
}

/// Fewer points, none further off than [e] (Douglas and Peucker).
fn simple(p: &[P], e: f64) -> Vec<P> {
    if p.len() < 3 { return p.to_vec() }
    let (a, b) = (p[0], p[p.len() - 1]);
    let l = dist(a, b);
    let off = |q: P| if l < 1e-6 { dist(a, q) } else { ((b.0 - a.0) * (a.1 - q.1) - (a.0 - q.0) * (b.1 - a.1)).abs() / l };
    let (mut far, mut at) = (0.0, 0);
    for i in 1..p.len() - 1 { let o = off(p[i]); if o > far { far = o; at = i } }
    if far <= e { return vec![a, b] }
    let mut l = simple(&p[..=at], e);
    l.pop();
    l.extend(simple(&p[at..], e));
    l
}

/// A soft line through the points: a quadratic per corner, sharp ones kept.
fn curve(p: &[P], closed: bool, put: &dyn Fn(P) -> (i64, i64)) -> String {
    let mid = |a: P, b: P| ((a.0 + b.0) / 2.0, (a.1 + b.1) / 2.0);
    let sharp = |a: P, b: P, c: P| {
        let (u, v) = ((b.0 - a.0, b.1 - a.1), (c.0 - b.0, c.1 - b.1));
        (u.0 * v.0 + u.1 * v.1) / (dist(a, b) * dist(b, c)).max(1e-9) < 0.25
    };
    let s = |q: P| { let (x, y) = put(q); format!("{x} {y}") };
    let n = p.len();
    if n < 2 { return String::new() }
    let mut out;
    if closed && n > 3 {
        let p = &p[..n - 1];
        let n = p.len();
        out = format!("M{}", s(mid(p[n - 1], p[0])));
        for i in 0..n {
            let (a, b, c) = (p[(i + n - 1) % n], p[i], p[(i + 1) % n]);
            if sharp(a, b, c) { out += &format!("L{}L{}", s(b), s(mid(b, c))) } else { out += &format!("Q{} {}", s(b), s(mid(b, c))) }
        }
        out += "Z";
    } else {
        out = format!("M{}", s(p[0]));
        for i in 1..n - 1 {
            let to = if i == n - 2 { p[n - 1] } else { mid(p[i], p[i + 1]) };
            if sharp(p[i - 1], p[i], p[i + 1]) { out += &format!("L{}L{}", s(p[i]), s(to)) } else { out += &format!("Q{} {}", s(p[i]), s(to)) }
        }
        if n == 2 { let (a, b) = (put(p[0]), put(p[1])); out += &format!("L{} {}", if a == b { b.0 + 1 } else { b.0 }, b.1) }
    }
    out
}
