// cover: paints a leather notebook cover, seen from above, lit from the upper left.
// usage: cover W H leather.ppm out.pam [engraving.pgm body.pgm cx cy width]   (masks: white = pressed)
use std::{env,fs};
fn pnm(p:&str)->(usize,usize,usize,Vec<f32>){let b=fs::read(p).unwrap();let mut i=0;let mut t=vec![];
 while t.len()<4{while b[i].is_ascii_whitespace(){i+=1}let s=i;while !b[i].is_ascii_whitespace(){i+=1}t.push(String::from_utf8_lossy(&b[s..i]).to_string());}
 i+=1;let c=if t[0]=="P6"{3}else{1};(t[1].parse().unwrap(),t[2].parse().unwrap(),c,b[i..].iter().map(|v|*v as f32/255.).collect())}
fn h2(x:i32,y:i32,s:u32)->f32{let mut n=(x as u32).wrapping_mul(374761393).wrapping_add((y as u32).wrapping_mul(668265263)).wrapping_add(s.wrapping_mul(2246822519));n=(n^(n>>13)).wrapping_mul(1274126177);n^=n>>16;(n&0xffffff) as f32/16777215.}
fn vn(x:f32,y:f32,s:u32)->f32{let(a,b)=(x.floor(),y.floor());let(u,v)=(x-a,y-b);let(u,v)=(u*u*(3.-2.*u),v*v*(3.-2.*v));let(a,b)=(a as i32,b as i32);
 let p=h2(a,b,s)*(1.-u)+h2(a+1,b,s)*u;let q=h2(a,b+1,s)*(1.-u)+h2(a+1,b+1,s)*u;p*(1.-v)+q*v}
fn fbm(x:f32,y:f32,s:u32)->f32{let mut r=0.;let mut a=0.5;let mut f=1.;for o in 0..4{r+=a*vn(x*f,y*f,s+o);a*=0.5;f*=2.03}r/0.9375}
fn ss(a:f32,b:f32,x:f32)->f32{let t=((x-a)/(b-a)).clamp(0.,1.);t*t*(3.-2.*t)}
fn blur(v:&[f32],w:usize,h:usize,sig:f32)->Vec<f32>{let r=(sig*3.).ceil() as i32;let k:Vec<f32>=(-r..=r).map(|i|(-(i*i) as f32/(2.*sig*sig)).exp()).collect();let s:f32=k.iter().sum();
 let mut t=vec![0.;w*h];let mut o=vec![0.;w*h];
 for y in 0..h{for x in 0..w{let mut a=0.;for i in -r..=r{a+=k[(i+r)as usize]*v[y*w+(x as i32+i).clamp(0,w as i32-1)as usize]}t[y*w+x]=a/s}}
 for y in 0..h{for x in 0..w{let mut a=0.;for i in -r..=r{a+=k[(i+r)as usize]*t[(y as i32+i).clamp(0,h as i32-1)as usize*w+x]}o[y*w+x]=a/s}}o}
fn sdr(x:f32,y:f32,w:f32,h:f32,r:f32)->f32{let qx=(x-w/2.).abs()-(w/2.-r);let qy=(y-h/2.).abs()-(h/2.-r);(qx.max(0.).powi(2)+qy.max(0.).powi(2)).sqrt()+qx.max(qy).min(0.)-r}
fn mix(a:[f32;3],b:[f32;3],t:f32)->[f32;3]{[a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t]}
fn lin(c:u32)->[f32;3]{[((c>>16)&255) as f32/255.,((c>>8)&255) as f32/255.,(c&255) as f32/255.]}
fn main(){let a:Vec<String>=env::args().collect();let(w,h):(usize,usize)=(a[1].parse().unwrap(),a[2].parse().unwrap());
 let(lw,lh,_,l)=pnm(&a[3]);assert!(lw>=w&&lh>=h,"leather {}x{}",lw,lh);let n=w*h;let(wf,hf)=(w as f32,h as f32);
 // the photograph gives grain and creases (its own light also comes from above left) and cloudy tone
 let mut lum=vec![0.;n];for y in 0..h{for x in 0..w{let i=((y+(lh-h)/2)*lw+x+(lw-w)/2)*3;lum[y*w+x]=0.3*l[i]+0.59*l[i+1]+0.11*l[i+2]}}
 let broad=blur(&lum,w,h,40.);let mean:f32=broad.iter().sum::<f32>()/n as f32;
 // press masks
 let mut line=vec![0.;n];let mut body=vec![0.;n];
 if a.len()>5{for(k,m)in[(5,&mut line),(6,&mut body)]{let(mw,mh,_,d)=pnm(&a[k]);let cx:usize=a[7].parse().unwrap();let cy:usize=a[8].parse().unwrap();
  for y in 0..mh{for x in 0..mw{let(px,py)=(x+cx-mw/2,y+cy-mh/2);if px<w&&py<h{m[py*w+px]=d[y*mw+x]}}}}}
 let l1=blur(&line,w,h,1.3);let l3=blur(&line,w,h,5.);let b1=blur(&body,w,h,2.6);
 // height field, in pixels
 const HINGE:f32=104.;const INSET:f32=30.;const SL:f32=82.;
 let r=26.;let stitch_r=30.;
 let left=HINGE+22.; // stitched frame starts right of the hinge
 let mut ht:Vec<f32>=vec![0.;n];let mut sd=vec![0.;n];let mut thr:Vec<f32>=vec![0.;n];let mut tone=vec![0.;n];
 let(fw,fh)=(wf-left-INSET,hf-2.*INSET);
 // stitch length fitted to each side
 let _=SL;
 let mut per=vec![]; // samples along the frame: position, tangent
 {let segs=[(stitch_r,0.,fw-stitch_r,0.),(fw,stitch_r,fw,fh-stitch_r),(fw-stitch_r,fh,stitch_r,fh),(0.,fh-stitch_r,0.,stitch_r)];
  let cs=[(fw-stitch_r,stitch_r,-90f32),(fw-stitch_r,fh-stitch_r,0.),(stitch_r,fh-stitch_r,90.),(stitch_r,stitch_r,180.)];
  for i in 0..4{let s=segs[i];let len=((s.2-s.0).powi(2)+(s.3-s.1).powi(2)).sqrt();let k=len as usize;for j in 0..k{let t=j as f32/k as f32;per.push((s.0+(s.2-s.0)*t,s.1+(s.3-s.1)*t))}
   let c=cs[i];let k=(stitch_r*1.5708) as usize;for j in 0..k{let q=(c.2+90.*j as f32/k as f32).to_radians();per.push((c.0+stitch_r*q.cos(),c.1+stitch_r*q.sin()))}}}
 let tot=per.len();let pitch=tot as f32/(tot as f32/19.).round();let ns=(tot as f32/pitch).round() as usize;
 // stitches: slightly slanted rounded capsules
 for i in 0..ns{let c=(i as f32+0.5)*pitch;let j=0.9+0.2*h2(i as i32,3,9);let hl=6.1*j;let g=|q:f32|{let k=((q+tot as f32) as usize)%tot;per[k]};
  let(p,q)=(g(c-hl),g(c+hl));let(mut dx,mut dy)=(q.0-p.0,q.1-p.1);let m=(dx*dx+dy*dy).sqrt();dx/=m;dy/=m;let o=1.0;
  let(ax,ay,bx,by)=(p.0-dy*o+left,p.1+dx*o+INSET,q.0+dy*o+left,q.1-dx*o+INSET);let t=0.86+0.24*h2(i as i32,7,5);
  let rr=2.5;for y in(ay.min(by)-6.)as usize..(ay.max(by)+7.)as usize{for x in(ax.min(bx)-6.)as usize..(ax.max(bx)+7.)as usize{if x>=w||y>=h{continue}
   let(fx,fy)=(x as f32+0.5,y as f32+0.5);let(ux,uy)=(bx-ax,by-ay);let k=(((fx-ax)*ux+(fy-ay)*uy)/(ux*ux+uy*uy)).clamp(0.,1.);let d=((fx-ax-k*ux).powi(2)+(fy-ay-k*uy).powi(2)).sqrt();
   let cov=ss(rr+0.6,rr-0.6,d);let id=y*w+x;if cov>thr[id]{thr[id]=cov;tone[id]=t*(0.93+0.07*((k*hl*2.+d)*2.2).sin())}
   // thread rises in the middle, dips into its holes at the ends
   let z=(1.-(d/rr).powi(2)).max(0.).sqrt()*2.1*(0.55+0.45*(k*3.1416).sin());if z>0.{ht[id]=ht[id].max(z)}}}}
 for y in 0..h{for x in 0..w{let id=y*w+x;let(fx,fy)=(x as f32+0.5,y as f32+0.5);
  let wob=(fbm(fx/60.,fy/60.,1)-0.5)*3.0;let d=-(sdr(fx,fy,wf,hf,r)+1.6)+wob*0.7-0.5;sd[id]=d;
  // turned-in edge: rolls over about 20 px
  let e=(1.-(d/20.).clamp(0.,1.)).powi(2)*-9.;
  // hinge: a wide soft gutter with a crisp tooled line each side
  let hx=(fx-HINGE)/8.;let g=-4.2*(-hx*hx).exp();
  // stitch channel
  let s=sdr(fx-left,fy-INSET,fw,fh,stitch_r).abs();let c=-2.2*(-(s/5.0).powi(2)).exp();
  let p=-2.3*l1[id]-1.0*l3[id]-1.5*b1[id];
  ht[id]+=e+g+c+p;}}
 let hs=blur(&ht,w,h,0.8);
 let base=[lin(0x181e2b),lin(0x272f41),lin(0x464f63)];let tan=lin(0x8a6f55);let thread=lin(0x93866c);
 let mut out=format!("P7\nWIDTH {}\nHEIGHT {}\nDEPTH 4\nMAXVAL 255\nTUPLTYPE RGB_ALPHA\nENDHDR\n",w,h).into_bytes();
 for y in 0..h{for x in 0..w{let id=y*w+x;let(fx,fy)=(x as f32,y as f32);let d=sd[id];
  let g=|xx:i32,yy:i32|hs[yy.clamp(0,h as i32-1)as usize*w+xx.clamp(0,w as i32-1)as usize];let(xi,yi)=(x as i32,y as i32);
  let(gx,gy)=((g(xi+1,yi)-g(xi-1,yi))*0.5,(g(xi,yi+1)-g(xi,yi-1))*0.5);
  let nl=1./(gx*gx+gy*gy+1.).sqrt();let lx=(-0.50f32,-0.60f32,0.62f32);let ndl=(-gx*lx.0-gy*lx.1+lx.2)*nl/0.62; // 1 on flat leather
  let press=(l1[id]*1.0).clamp(0.,1.);let pb=b1[id].clamp(0.,1.);
  let mut detail=(lum[id]-broad[id])/mean; detail*=1.15-0.62*press-0.30*pb; // pressing irons the grain flat
  let cloud=(broad[id]/mean-1.)*0.9+(fbm(fx/330.,fy/330.,20)-0.5)*0.30;
  let lightfall=0.17*(1.-(fx/wf*0.8+fy/hf*1.2));
  let mut v=0.42+cloud*0.55+lightfall;
  // hands: the outer edge and lower right corner are where it is held and opened
  let hold=(-((fx-wf)/170.).powi(2)-((fy-hf*0.62)/330.).powi(2)).exp()*0.24+(-((fx-wf)/210.).powi(2)-((fy-hf)/230.).powi(2)).exp()*0.22;
  v+=hold*(0.6+0.8*fbm(fx/50.,fy/50.,40));
  v=v.clamp(0.,1.);let mut c=if v<0.5{mix(base[0],base[1],v*2.)}else{mix(base[1],base[2],v*2.-1.)};
  // wear: edges and corners rubbed through to a warm tan, broken up by the grain
  let cd=((fx.min(wf-fx)).powi(2)+(fy.min(hf-fy)).powi(2)).sqrt();let corner=ss(95.,12.,cd);
  let nn=fbm(fx/16.,fy/16.,60)*0.55+fbm(fx/90.,fy/90.,70)*0.75;
  let rub=ss(9.,1.,(d-3.2).abs())*ss(0.55,0.95,nn+0.32*corner)*0.62+corner*ss(26.,3.,d)*ss(0.45,0.9,nn+detail*0.8)*0.45;
  c=mix(c,tan,rub.clamp(0.,0.72));
  // ink-dark burnish inside the press
  let dk=1.-0.52*press-0.21*pb-0.10*l3[id];
  let sh=(1.+(ndl-1.)*0.95).max(0.12);
  let mut o=[0.;3];for k in 0..3{o[k]=c[k]*(1.+detail*0.95)*dk*sh}
  // soft sheen on slopes facing the light
  let spec=((ndl-1.10).max(0.)*0.30).min(0.26)*(1.-thr[id]);for k in 0..3{o[k]+=spec*[0.72,0.80,0.95][k]}
  // contact shade beside each stitch is in the channel; thread on top
  let t=thr[id];if t>0.{let q=[thread[0]*tone[id]*sh,thread[1]*tone[id]*sh,thread[2]*tone[id]*sh];o=mix(o,q,t)}
  let al=ss(-0.6,0.8,d);
  for k in 0..3{out.push((o[k].clamp(0.,1.)*255.+0.5) as u8)}out.push((al*255.) as u8)}}
 fs::write(&a[4],out).unwrap()}
