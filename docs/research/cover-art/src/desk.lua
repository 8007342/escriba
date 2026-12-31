-- approximate copy of WoodPainter and the left coils, for previews only. lua desk.lua W H cx cy cw ch  -> desk.svg coils.svg
local W,H,cx,cy,cw,ch=table.unpack(arg); W,H,cx,cy,cw,ch=W+0,H+0,cx+0,cy+0,cw+0,ch+0
math.randomseed(7); local r=math.random; local o={}
local function p(s,...) o[#o+1]=string.format(s,...) end
local function mx(a,b,t) local s="#" for i=0,2 do local x,y=(a>>(16-8*i))&255,(b>>(16-8*i))&255; s=s..string.format("%02x",math.floor(x+(y-x)*t+.5)) end return s end
p('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">',2*W,2*H,W,H)
local T={0x8B5A2B,0x7A4E26,0x94633A,0x835330}
for k=0,H//180 do local t=T[k%4+1]; local top=k*180
 for j=0,17 do local q=j/17; p('<rect x="0" y="%d" width="%d" height="11" fill="%s"/>',top+j*10,W,q<.5 and mx(t,0xffffff,.06*(1-2*q)) or mx(t,0,.12*(2*q-1))) end
 for i=1,30 do local y=top+r()*180; local a,w,f=2+r()*7,120+r()*380,r()*6.28; local d={} for x=0,W+8,8 do local yy=y+math.sin(x/w*6.283+f)*a+math.sin(x/(w*.37)+f*1.7)*a*.3; yy=math.max(top,math.min(top+180,yy)); d[#d+1]=string.format("%s%d %.1f",x==0 and "M" or "L",x,yy) end
  local dk=r()<.5; p('<path d="%s" fill="none" stroke="%s" stroke-opacity="%s" stroke-width="%.1f"/>',table.concat(d),dk and mx(t,0x2b160a,.35+r()*.3) or mx(t,0xffe0b2,.2+r()*.2),dk and .55 or .35,.6+r()*1.6) end
 p('<rect x="0" y="%d" width="%d" height="2" fill="#2e1a0b" fill-opacity=".67"/>',top-1,W) end
p('</svg>'); io.open("desk.svg","w"):write(table.concat(o)); o={}
p('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">',2*W,2*H,W,H)
local n=math.floor((ch-14)/24); local y0=cy+(ch-(n-1)*24)/2
for i=0,n-1 do local y=y0+i*24; local hx=cx+15; p('<circle cx="%.1f" cy="%.1f" r="4.8" fill="#5a647a" fill-opacity=".6"/><circle cx="%.1f" cy="%.1f" r="3.9" fill="#0a0d14"/>',hx+.5,y+.7,hx,y)
 local l,rr=cx-16,hx+1; local mxx,rx,my,ry=(l+rr)/2,(rr-l)/2,y-2.9,7.2; local function arc(a,b,dx,dy) local d="" for k=0,24 do local t=a+(b-a)*k/24; d=d..string.format("%s%.2f %.2f",k==0 and "M" or "L",mxx+dx+rx*math.cos(t),my+dy+ry*math.sin(t)) end return d end
 for _,s in ipairs{{1.7,5,1.5,2.4,"#000",.3},{.55*3.1416,3.4,0,0,"#5e636b",1},{.62*3.1416,2.4,0,-.2,"#b9bfc6",1},{1.05*3.1416,1.2,0,-.5,"#fff",.9}} do p('<path d="%s" fill="none" stroke="%s" stroke-opacity="%s" stroke-width="%s" stroke-linecap="round"/>',arc(s[1],(s[2]==1.2 and 1.75 or 1.9)*3.1416,s[3],s[4]),s[5],s[6],s[2]) end end
p('</svg>'); io.open("coils.svg","w"):write(table.concat(o))
