set -e
mask(){ sed 's/currentColor/#000/' art/$1.svg > k.svg; magick -background white -density 192 k.svg -resize $2x -colorspace gray -negate -depth 8 $1-$2.pgm; }
for w in 710 432; do mask engraving $w; mask body $w; done
./cover 976 1380 leather.ppm wide.pam
./cover 976 1380 leather.ppm wide-e.pam engraving-710.pgm body-710.pgm 536 640 0
./cover 620 1380 leather.ppm tall.pam
./cover 620 1380 leather.ppm tall-e.pam engraving-432.pgm body-432.pgm 359 620 0
