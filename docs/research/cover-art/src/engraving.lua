-- Builds the axolotl and pen as vector paths. usage: lua engraving.lua outdir
local out=arg[1]
local sin,cos,pi,sqrt,max,min,abs=math.sin,math.cos,math.pi,math.sqrt,math.max,math.min,math.abs
local function cr(P,n) -- catmull-rom samples; P rows of any width
  local R={}
  for i=1,#P-1 do local a,b,c,d=P[max(i-1,1)],P[i],P[i+1],P[min(i+2,#P)]
    for j=0,n-1 do local t=j/n; local r={}
      for k=1,#b do r[k]=0.5*(2*b[k]+(c[k]-a[k])*t+(2*a[k]-5*b[k]+4*c[k]-d[k])*t*t+(3*b[k]-a[k]-3*c[k]+d[k])*t^3) end
      R[#R+1]=r end end
  R[#R+1]=P[#P]; return R end
-- spine: x,y,half width
local SP=cr({{262,292,70},{322,388,66},{372,492,82},{402,600,74},{440,706,56},{512,800,54},{615,842,47},{704,800,33},{742,716,16},{748,640,3}},14)
for _=1,70 do local D={SP[1]} for i=2,#SP-1 do local a,b,c=SP[i-1],SP[i],SP[i+1]; D[i]={(a[1]+2*b[1]+c[1])/4,(a[2]+2*b[2]+c[2])/4,(a[3]+2*b[3]+c[3])/4} end D[#SP]=SP[#SP]; SP=D end
local fx,fy=-0.53,-0.848; local sx,sy=-fy,fx   -- head forward, side
local hx,hy=262,292
local function cap(px,py,a,b,ra,rb) local dx,dy=b[1]-a[1],b[2]-a[2]
  local t=((px-a[1])*dx+(py-a[2])*dy)/(dx*dx+dy*dy); t=max(0,min(1,t))
  return sqrt((px-a[1]-t*dx)^2+(py-a[2]-t*dy)^2)-(ra+(rb-ra)*t) end
local function smin(a,b,k) local h=max(k-abs(a-b),0)/k; return min(a,b)-h*h*k/4 end
-- legs: shoulder, elbow, wrist
local function leg(a,b,c,dir,w)
  local L={segs={},toes={},wrist=c}
  local X=cr({a,b,c},6); for i=1,#X-1 do local t=(i-1)/(#X-1); L.segs[i]={X[i],X[i+1],w*(1.3-0.55*t),w*(1.3-0.55*(t+1/(#X-1)))} end
  for i=0,3 do local g=dir+(i-1.5)*0.56; local l=(i==0 or i==3) and 44 or 56
    L.toes[#L.toes+1]={c,{c[1]+l*cos(g),c[2]+l*sin(g)},8.5,6} end
  return L end
local LEGS={
 leg({398,452},{486,452},{548,412},-0.72,23),
 leg({318,470},{246,512},{218,578},1.85,23),
 leg({430,655},{522,652},{578,604},-0.78,24),
 leg({382,660},{310,710},{292,782},1.75,24)}
local function F(x,y)
  local d=1e9
  for i=1,#SP-1 do local a,b=SP[i],SP[i+1]; d=min(d,cap(x,y,a,b,a[3],b[3])) end
  local u=(x-hx)*fx+(y-hy)*fy; local v=(x-hx)*sx+(y-hy)*sy
  -- broad head, slightly flat snout
  local a,b=(u>0) and 88 or 96,128
  local k=((abs(u)/a)^2.25+(abs(v)/b)^2.25)^(1/2.25); local hd=(k-1)*min(a,b)
  d=smin(d,hd,46)
  for _,L in ipairs(LEGS) do local e=1e9
    for _,s in ipairs(L.segs) do e=smin(e,cap(x,y,s[1],s[2],s[3],s[4]),3) end
    for _,s in ipairs(L.toes) do e=smin(e,cap(x,y,s[1],s[2],s[3],s[4]),7) end
    d=smin(d,e,44) end
  return d end
-- trace zero contour by walking along the tangent, with Newton correction
local function grad(x,y) local e=.5; local gx,gy=(F(x+e,y)-F(x-e,y)),(F(x,y+e)-F(x,y-e)); local l=sqrt(gx*gx+gy*gy)+1e-9; return gx/l,gy/l,l end
local function snap(x,y) for _=1,6 do local gx,gy,l=grad(x,y); local d=F(x,y)/l; x=x-gx*d; y=y-gy*d end; return x,y end
local tip=SP[#SP]
local x,y=snap(tip[1],tip[2]-6); local C={{x,y}}; local x0,y0=x,y
for i=1,20000 do local gx,gy=grad(x,y); x,y=snap(x+gy*1.5,y-gx*1.5); C[#C+1]={x,y}
  if i>50 and (x-x0)^2+(y-y0)^2<1.6 then break end end
io.stderr:write("contour points ",#C,"\n")
-- light smoothing
for _=1,28 do local D={} for i=1,#C do local a,b,c=C[(i-2)%#C+1],C[i],C[i%#C+1]; D[i]={(a[1]+2*b[1]+c[1])/4,(a[2]+2*b[2]+c[2])/4} end C=D end
-- simplification (Douglas-Peucker) then Catmull-Rom beziers
local function dp(P,eps) local keep={[1]=true,[#P]=true}
  local function go(i,j) local a,b=P[i],P[j]; local dx,dy=b[1]-a[1],b[2]-a[2]; local l=sqrt(dx*dx+dy*dy); local m,mi=0
    for k=i+1,j-1 do local p=P[k]; local d=l<1e-6 and sqrt((p[1]-a[1])^2+(p[2]-a[2])^2) or abs((p[1]-a[1])*dy-(p[2]-a[2])*dx)/l; if d>m then m,mi=d,k end end
    if mi and (m>eps or j-i>40) then if m<=eps then mi=(i+j)//2 end keep[mi]=true; go(i,mi); go(mi,j) end end
  go(1,#P); local R={} for i=1,#P do if keep[i] then R[#R+1]=P[i] end end return R end
local function f(v) local s=string.format("%.1f",v):gsub("%.0$",""); return s end
local function R1(v) return math.floor(v*10+.5)/10 end
local function bez(P,closed) -- centripetal-ish tangents to avoid overshoot
  local n=#P; local function p(i) if closed then return P[(i-1)%n+1] else return P[max(1,min(n,i))] end end
  local s={"M"..f(P[1][1]).." "..f(P[1][2])}
  for i=1,closed and n or n-1 do local a,b,c,d=p(i-1),p(i),p(i+1),p(i+2)
    local function D(q,r) return sqrt((q[1]-r[1])^2+(q[2]-r[2])^2)+1e-6 end
    local l=D(b,c)
    local function tan(q,r,t) local l1,l2=D(q,r),D(r,t); return (((r[1]-q[1])/l1*l2+(t[1]-r[1])/l2*l1)/(l1+l2)),(((r[2]-q[2])/l1*l2+(t[2]-r[2])/l2*l1)/(l1+l2)) end
    local t1x,t1y=tan(a,b,c); local t2x,t2y=tan(b,c,d)
    local ox,oy=R1(b[1]),R1(b[2]); local r={b[1]+t1x*l/3-ox,b[2]+t1y*l/3-oy,c[1]-t2x*l/3-ox,c[2]-t2y*l/3-oy,R1(c[1])-ox,R1(c[2])-oy}
    local o="c"; for k=1,6 do local v=f(r[k]); if v=="-0" then v="0" end; v=v:gsub("^(-?)0%.","%1."); o=o..((k>1 and v:sub(1,1)~="-") and " " or "")..v end s[#s+1]=o end
  return table.concat(s)..(closed and "Z" or "") end
local EVEN
-- a pen stroke of varying width along polyline Q, w(t,angle)
local function stroke(Q,w,even) local n=#Q; local A,B={},{}; local len={0}
  for i=2,n do len[i]=len[i-1]+sqrt((Q[i][1]-Q[i-1][1])^2+(Q[i][2]-Q[i-1][2])^2) end
  for i=1,n do local a,b=Q[max(1,i-2)],Q[min(n,i+2)]; local th=math.atan(b[2]-a[2],b[1]-a[1])
    local h=w(len[i]/len[n],th,len[i],len[n],Q[i])/2; A[i]={Q[i][1]-sin(th)*h,Q[i][2]+cos(th)*h}; B[n+1-i]={Q[i][1]+sin(th)*h,Q[i][2]-cos(th)*h} end
  if even then A=EVEN(A);B=EVEN(B) else A=dp(A,.3);B=dp(B,.3) end for _,p in ipairs(B) do A[#A+1]=p end
  return bez(A,true) end
local function space(P) local R={P[1]}; local acc=0
  for i=2,#P do acc=acc+sqrt((P[i][1]-P[i-1][1])^2+(P[i][2]-P[i-1][2])^2); local near=1e9
    for _,g in ipairs(LEGS) do near=min(near,sqrt((P[i][1]-g.wrist[1])^2+(P[i][2]-g.wrist[2])^2)) end
    if acc>=(near<72 and 5 or 17) then R[#R+1]=P[i]; acc=0 end end
  R[#R]=P[#P]; return R end
EVEN=space
local function smooth(t) t=max(0,min(1,t)); return t*t*(3-2*t) end
-- the contour ends a little before the tip on the pen's side
local which=C[60][1]>C[1][1]  -- true: contour leaves along the outer (right) side
if which then local R={} for i=#C,1,-1 do R[#R+1]=C[i] end C=R end
local gap=34; local Q={} for i=6,#C-gap do Q[#Q+1]=C[i] end
local NA=math.rad(-38)
local W=function(t,th,l,L) local w=9.5+8.5*abs(sin(th-NA)); return w*(0.25+0.75*smooth(l/90))*(0.40+0.60*smooth((L-l)/110)) end
local W0=W; W=function(t,th,l,L,p) local m=1; for _,g in ipairs(LEGS) do local d=sqrt((p[1]-g.wrist[1])^2+(p[2]-g.wrist[2])^2); m=min(m,0.56+0.44*smooth((d-40)/50)) end return W0(t,th,l,L)*m end
local line=stroke(Q,W,true)
local endp=Q[#Q]
-- gills
local function loc(u,v) return {hx+fx*u+sx*v,hy+fy*u+sy*v} end
local gills,gc={}, {}
local G={{u=48,v=111,a=46,l=160,c=-40},{u=2,v=130,a=10,l=182,c=-34},{u=-46,v=119,a=-26,l=158,c=-26}}
for _,sd in ipairs{1,-1} do for _,g in ipairs(G) do
  local P={}; local p={g.u,g.v}; local n=36
  for i=0,n do local t=i/n; P[#P+1]=loc(p[1],p[2]*sd); local a=math.rad(g.a+g.c*(t^1.3)); p={p[1]+sin(a)*g.l/n,p[2]+cos(a)*g.l/n} end
  gc[#gc+1]=bez(dp(P,.3))
  gills[#gills+1]=stroke(P,function(t) return 16*(1-t)^0.8+2 end)
  local nf=9
  for k=1,nf do local t=0.17+0.76*(k-1)/(nf-1); local i=math.floor(t*n)+1; local a,b=P[max(1,i-1)],P[min(#P,i+1)]
    local th=math.atan(b[2]-a[2],b[1]-a[1]); local ll=62*(0.30+0.70*sin(pi*(0.10+0.80*t))^0.9)
    for _,q in ipairs{1,-1} do local an=th+q*1.08; local bx,by=P[i][1],P[i][2]; local an2=an-q*0.62
      local mx,my=bx+cos(an)*ll*.5,by+sin(an)*ll*.5; local tx,ty=mx+cos(an2)*ll*.5,my+sin(an2)*ll*.5
      local ex,ey=-sin(an)*4.6,cos(an)*4.6; local t2x,t2y=-sin(an2)*1.5,cos(an2)*1.5
      gills[#gills+1]="M"..f(bx+ex).." "..f(by+ey).."Q"..f(mx+ex*.9).." "..f(my+ey*.9).." "..f(tx+t2x).." "..f(ty+t2y).."L"..f(tx-t2x).." "..f(ty-t2y).."Q"..f(mx-ex*.9).." "..f(my-ey*.9).." "..f(bx-ex).." "..f(by-ey).."Z" end end
end end
-- face
local function circ(c,r) return string.format("M%s %sa%s %s 0 1 0 %s 0a%s %s 0 1 0 %s 0Z",f(c[1]-r),f(c[2]),f(r),f(r),f(2*r),f(r),f(r),f(-2*r)) end
local face={circ(loc(30,72),12),circ(loc(30,-72),12)}
do local X={} for i=0,24 do local t=i/24*2-1; X[#X+1]=loc(10-17*(1-t*t),t*36) end
  face[#face+1]=stroke(X,function(t) return 4+5*sin(pi*t) end) end
-- pen: axis from nib point
local ax,ay=0.44,-0.898; local px,py=-ay,ax
local function pl(u,v) return {endp[1]+ax*u+px*v,endp[2]+ay*u+py*v} end
local function lathe(P) local S=cr(P,6); local A={} for _,p in ipairs(S) do A[#A+1]=pl(p[1],p[2]) end
  for i=#S,1,-1 do A[#A+1]=pl(S[i][1],-S[i][2]) end
  local s={} for i,p in ipairs(A) do s[#s+1]=(i==1 and "M" or "L")..f(p[1]).." "..f(p[2]) end return table.concat(s).."Z" end
local nib=lathe{{0,1.6},{18,4.2},{42,10.5},{66,20},{86,26.5},{100,27.5},{114,24},{124,20.5}}
local slit=lathe{{17,1.0},{40,1.9},{62,2.3}}..circ(pl(70,0),6.6)
local grip=lathe{{131,20.5},{150,21},{175,22.5},{200,25.5},{212,27}}
local band=lathe{{219,29.5},{231,29.8}}
local barrel=lathe{{238,29.5},{290,31},{350,30.5},{420,27.5},{480,22.5},{508,18},{518,12.5},{522,5}}
local penp=nib..slit..grip..band..barrel
local body=bez(space(C),true)
local VB="-50 0 1080 900"
local function wr(n,s) local h=io.open(out.."/"..n,"w"); h:write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="'..VB..'">'..s..'</svg>\n'); h:close() end
local gl=table.concat(gills)
wr("engraving.svg",'<title>An axolotl being drawn by a pen</title><g fill="currentColor"><path id="line" d="'..line..'"/><path id="gills" d="'..gl..'"/><path id="face" d="'..table.concat(face)..'"/><path id="pen" fill-rule="evenodd" d="'..penp..'"/></g>')
wr("body.svg",'<title>Axolotl silhouette, for a shallow press</title><path fill="currentColor" d="'..body..'"/>')
wr("strokes.svg",'<title>Centre lines for a draw-on mask; the outline ends at the nib</title><g fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path id="outline" stroke-width="22" d="'..bez(space(Q))..'"/><g id="gill-stems" stroke-width="124">'..('<path d="'..table.concat(gc,'"/><path d="')..'"/>')..'</g></g>')
print("nib point",endp[1],endp[2],"axis",ax,ay)
