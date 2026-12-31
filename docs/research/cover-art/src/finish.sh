# finish.sh OUTDIR: WebP files and contact sheet from the painted .pam files
set -e
D=$1; Z="-define webp:method=6"; A="-define webp:alpha-quality=70"
magick wide.pam -quality 43 $Z $A $D/cover-wide.webp
magick wide-e.pam -quality 46 $Z $A $D/cover-wide-debossed.webp
magick tall.pam -quality 58 $Z $A $D/cover-tall.webp
magick tall-e.pam -quality 58 $Z $A $D/cover-tall-debossed.webp
for k in wide tall; do ./press $k.pam $k-e.pam $k-p.pam
 magick $k-p.pam -channel A -blur 0x0.6 -level 2%,92% +channel -quality 50 $Z -define webp:alpha-quality=55 $D/press-$k.webp
 magick $k-e.pam -background '#272F3F' -alpha remove -resize x36 -quality 60 $Z $D/placeholder-$k.webp; done
magick endp.png -resize 720x -quality 90 $Z $D/endpaper.webp
magick $D/cover-wide-debossed.webp w.png; magick $D/cover-tall-debossed.webp t.png
magick $D/cover-tall.webp $D/press-tall.webp -composite tc.png
sh prev.sh 1180 820 w.png 322 30 537 760 ipad.png
sh prev.sh 390 844 t.png 24 24 352 784 phone.png
sh prev.sh 390 844 tc.png 24 24 352 784 phone2.png
magick ipad.png -resize 1180x ipad1.png; magick phone.png -resize 390x p1.png; magick phone2.png -resize 390x p2.png
P='#ece7dc'
magick $D/cover-wide.webp -background $P -alpha remove -resize x560 c1.png
magick $D/cover-tall.webp -background $P -alpha remove -resize x560 c2.png
magick $D/press-wide.webp -background '#7d8798' -alpha remove -resize x560 c3.png
sed 's/currentColor/#1F2E5A/' $D/engraving.svg > k.svg; magick -background $P k.svg -resize 520x c4.png
magick $D/endpaper.webp -resize x560 c5.png
magick \( ipad1.png p1.png p2.png -background $P -gravity north -bordercolor $P -border 10 +append \) \( c1.png c2.png c3.png c4.png c5.png -background $P -gravity center -bordercolor $P -border 10 +append \) -background $P -gravity west -append -quality 72 $Z $D/contact-sheet.webp
