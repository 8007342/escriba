# prev W H cover cx cy cw ch out
set -e
lua desk.lua $1 $2 $4 $5 $6 $7
magick desk.svg desk.png; magick -background none coils.svg coils.png
magick $3 -resize $((2*$6))x$((2*$7))! c2.png
magick desk.png \( -size $((2*$1))x$((2*$2)) xc:none c2.png -geometry +$((2*$4+10))+$((2*$5+18)) -composite -channel RGB -evaluate set 0 +channel -blur 0x26 -channel A -evaluate multiply 0.45 +channel \) -geometry +0+0 -composite c2.png -geometry +$((2*$4))+$((2*$5)) -composite coils.png -geometry +0+0 -composite -alpha off $8
