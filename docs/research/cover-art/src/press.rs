// press: plain.pam engraved.pam out.pam -> black/white with alpha, that turns the plain cover into the engraved one
use std::{env,fs};
fn pam(p:&str)->(usize,usize,Vec<u8>){let b=fs::read(p).unwrap();let e=b.windows(7).position(|w|w==b"ENDHDR\n").unwrap()+7;let h=String::from_utf8_lossy(&b[..e]).to_string();let g=|k:&str|h.lines().find(|l|l.starts_with(k)).unwrap()[k.len()+1..].parse().unwrap();(g("WIDTH"),g("HEIGHT"),b[e..].to_vec())}
fn main(){let a:Vec<String>=env::args().collect();let(w,h,p)=pam(&a[1]);let(_,_,e)=pam(&a[2]);
 let l=|v:&[u8],i:usize|(0.3*v[i*4] as f32+0.59*v[i*4+1] as f32+0.11*v[i*4+2] as f32)/255.;
 let mut o=format!("P7\nWIDTH {w}\nHEIGHT {h}\nDEPTH 4\nMAXVAL 255\nTUPLTYPE RGB_ALPHA\nENDHDR\n").into_bytes();
 for i in 0..w*h{let(x,y)=(l(&p,i),l(&e,i));let d=y-x;let(c,al)=if d<0.{([4u8,6,12],(-d/x.max(0.02)).min(1.))}else{([205,220,245],(d/(0.86-x)).clamp(0.,1.))};let al=if al<0.012{0.}else{al};
  if al==0.{o.extend([4,6,12,0])}else{o.extend(c);o.push((al*255.+0.5) as u8)}}
 fs::write(&a[3],o).unwrap()}
