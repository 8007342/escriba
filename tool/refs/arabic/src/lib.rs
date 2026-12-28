//! What every fitted stroke set shares: a glyph drawn from its outline,
//! thinned to its centreline, and a researched path walked along it.
use rustybuzz::ttf_parser;
use std::collections::{HashMap, VecDeque};

/// Pixels per em.
pub const RES: f64 = 220.0;
/// Template step along the path, in px.
pub const STEP: f64 = 5.0;
pub type P = (f64, f64);

pub struct Outline { pub polys: Vec<Vec<P>>, pub cur: P, pub dx: f64, pub dy: f64, pub k: f64 }
impl Outline {
    pub fn at(&self, x: f32, y: f32) -> P { ((x as f64 + self.dx) * self.k, -(y as f64 + self.dy) * self.k) }
    pub fn push(&mut self, p: P) { self.polys.last_mut().unwrap().push(p); self.cur = p; }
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
pub struct Mask { pub w: usize, pub h: usize, pub ox: f64, pub oy: f64, pub px: Vec<bool> }
impl Mask {
    pub fn draw(polys: &[Vec<P>], b: (f64, f64, f64, f64)) -> Mask {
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
    pub fn pos(&self, i: usize) -> P { (self.ox + (i % self.w) as f64 + 0.5, self.oy + (i / self.w) as f64 + 0.5) }
    pub fn around(&self, i: usize) -> impl Iterator<Item = usize> + '_ {
        let (x, y) = ((i % self.w) as i64, (i / self.w) as i64);
        (-1..=1).flat_map(move |dy| (-1..=1).map(move |dx| (dx, dy))).filter_map(move |(dx, dy)| {
            let (a, b) = (x + dx, y + dy);
            ((dx, dy) != (0, 0) && a >= 0 && b >= 0 && a < self.w as i64 && b < self.h as i64).then(|| b as usize * self.w + a as usize)
        })
    }
    pub fn parts(&self) -> Vec<Vec<usize>> {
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
    pub fn thin(&self, part: &[usize]) -> Vec<usize> {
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

pub fn dist(a: P, b: P) -> f64 { (a.0 - b.0).hypot(a.1 - b.1) }
pub fn bounds(ps: impl Iterator<Item = P>) -> (f64, f64, f64, f64) {
    ps.fold((f64::MAX, f64::MAX, f64::MIN, f64::MIN), |b, p| (b.0.min(p.0), b.1.min(p.1), b.2.max(p.0), b.3.max(p.1)))
}
pub fn resample(p: &[P], step: f64) -> Vec<P> {
    let mut out = vec![p[0]];
    for w in p.windows(2) { let n = (dist(w[0], w[1]) / step).ceil().max(1.0) as usize;
        for k in 1..=n { let t = k as f64 / n as f64; out.push((w[0].0 + t * (w[1].0 - w[0].0), w[0].1 + t * (w[1].1 - w[0].1))); } }
    out
}

/// Walks template [t] along the centreline [line]: each template point takes
/// a line pixel near it, and consecutive ones stay connected on the line and
/// move the way the template does.
pub fn walk(m: &Mask, line: &[usize], t: &[P]) -> Vec<P> {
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
pub fn smooth(p: &[P]) -> Vec<P> {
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
pub fn to_tip(m: &Mask, line: &[usize], p: &mut Vec<P>) {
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
pub fn eyes(m: &Mask) -> Vec<P> {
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
pub fn turns(path: &[P], eye: P) -> (f64, f64) {
    let at = |p: &P| (p.1 - eye.1).atan2(p.0 - eye.0);
    let (mut sum, mut low, mut high, mut cw, mut ccw) = (0.0f64, 0.0f64, 0.0f64, 0.0f64, 0.0f64);
    for w in path.windows(2) {
        let mut d = at(&w[1]) - at(&w[0]);
        if d > std::f64::consts::PI { d -= std::f64::consts::TAU } else if d < -std::f64::consts::PI { d += std::f64::consts::TAU }
        sum += d; low = low.min(sum); high = high.max(sum); cw = cw.max(sum - low); ccw = ccw.max(high - sum);
    }
    (cw.to_degrees(), ccw.to_degrees())
}

