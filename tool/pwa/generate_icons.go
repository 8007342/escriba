// generate_icons.go — Renders Escriba's crisp supersampled PWA icon set
// using only Go's standard library: a stylus that speaks. In the Aztec codices
// a curling scroll before the mouth is speech, and the tlatoani is "the one who
// speaks"; here the scroll flows from the pen. Turquoise, cochineal and gold,
// with the codices' black line.
package main

import (
	"fmt"
	"image"
	"image/color"
	"image/png"
	"math"
	"os"
	"path/filepath"
)

type vec2 struct{ x, y float64 }

func clamp01(v float64) float64 {
	if v < 0 {
		return 0
	}
	if v > 1 {
		return 1
	}
	return v
}

func lerp(a, b, t float64) float64 { return a + (b-a)*t }

func blend(dst, src color.NRGBA) color.NRGBA {
	sa := float64(src.A) / 255.0
	da := float64(dst.A) / 255.0
	outA := sa + da*(1-sa)
	if outA <= 1e-6 {
		return color.NRGBA{}
	}
	r := (float64(src.R)*sa + float64(dst.R)*da*(1-sa)) / outA
	g := (float64(src.G)*sa + float64(dst.G)*da*(1-sa)) / outA
	b := (float64(src.B)*sa + float64(dst.B)*da*(1-sa)) / outA
	return color.NRGBA{
		R: uint8(math.Round(clamp01(r/255.0) * 255)),
		G: uint8(math.Round(clamp01(g/255.0) * 255)),
		B: uint8(math.Round(clamp01(b/255.0) * 255)),
		A: uint8(math.Round(clamp01(outA) * 255)),
	}
}

func sdRoundBox(px, py, cx, cy, hw, hh, r float64) float64 {
	qx := math.Abs(px-cx) - (hw - r)
	qy := math.Abs(py-cy) - (hh - r)
	dx := math.Max(qx, 0)
	dy := math.Max(qy, 0)
	return math.Hypot(dx, dy) + math.Min(math.Max(qx, qy), 0) - r
}

func sdSegment(px, py, ax, ay, bx, by float64) float64 {
	pax, pay := px-ax, py-ay
	bax, bay := bx-ax, by-ay
	h := clamp01((pax*bax + pay*bay) / math.Max(bax*bax+bay*bay, 1e-9))
	return math.Hypot(pax-bax*h, pay-bay*h)
}

type dab struct{ x, y, r float64 }

// The speech scroll: one stroke of ink from the pen's tip, out, over and
// curling in, thin where the pen starts and round where it ends.
var scroll = func() []dab {
	var out []dab
	const n = 220
	const cx, cy = 0.415, 0.395
	for i := 0; i <= n; i++ {
		t := float64(i) / n
		// Angles run clockwise on screen from the lower right.
		ang := math.Pi*0.30 + t*math.Pi*2.72
		rad := lerp(0.318, 0.062, math.Pow(t, 0.92))
		w := lerp(0.010, 0.047, math.Pow(math.Min(1, t*2.4), 0.8))
		if t > 0.86 {
			w = lerp(0.047, 0.066, (t-0.86)/0.14)
		}
		out = append(out, dab{cx + rad*math.Cos(ang), cy + rad*math.Sin(ang), w})
	}
	return out
}()

func sdStroke(x, y float64, path []dab) float64 {
	d := math.Inf(1)
	for i := 1; i < len(path); i++ {
		p, q := path[i-1], path[i]
		d = math.Min(d, sdSegment(x, y, p.x, p.y, q.x, q.y)-(p.r+q.r)/2)
	}
	return d
}

var (
	cochineal = color.NRGBA{158, 38, 42, 255}
	deepRed   = color.NRGBA{112, 22, 32, 255}
	black     = color.NRGBA{34, 20, 24, 255}
	turquoise = color.NRGBA{38, 190, 178, 255}
	light     = color.NRGBA{150, 236, 222, 255}
	gold      = color.NRGBA{244, 188, 66, 255}
	cream     = color.NRGBA{250, 238, 208, 255}
)

func mix(a, b color.NRGBA, t float64) color.NRGBA {
	t = clamp01(t)
	return color.NRGBA{
		uint8(lerp(float64(a.R), float64(b.R), t)),
		uint8(lerp(float64(a.G), float64(b.G), t)),
		uint8(lerp(float64(a.B), float64(b.B), t)), 255}
}

// paint lays col where the distance d is negative, with a soft edge.
func paint(c, col color.NRGBA, d, edge float64) color.NRGBA {
	a := clamp01(0.5 - d/edge)
	if a <= 0 {
		return c
	}
	col.A = uint8(math.Round(float64(col.A) * a))
	return blend(c, col)
}

// shape says which silhouette a picture gets.
type shape int

const (
	rounded  shape = iota // transparent corners
	maskable              // full bleed, the art inside the safe zone
	bleed                 // full bleed, the art at full size (Apple)
)

func samplePixel(u, v float64, kind shape, small bool, edge float64) color.NRGBA {
	c := mix(cochineal, deepRed, math.Hypot(u-0.38, v-0.32)*0.95)
	scale := 1.0
	if kind == maskable {
		scale = 0.80
	}
	x, y := (u-0.5)/scale+0.5, (v-0.5)/scale+0.5
	edge /= scale

	// The codex's black line, thicker in the small icon.
	line := 0.020
	if small {
		line = 0.030
	}

	// The stylus, its tip where the scroll begins.
	const tipX, tipY = 0.604, 0.654
	dx, dy := (x-tipX)*math.Sqrt2/2, (y-tipY)*math.Sqrt2/2
	lx, ly := dx+dy, dy-dx // along the pen, across it
	nib := math.Max(math.Abs(ly)-0.070*clamp01(lx/0.140), math.Max(-lx, lx-0.142))
	barrel := math.Max(math.Abs(ly)-0.070, 0.140-lx)
	pen := math.Min(nib, barrel)

	d := sdStroke(x, y, scroll)
	c = paint(c, black, math.Min(d, pen)-line, edge)
	// Lit from the upper left.
	c = paint(c, mix(turquoise, light, 0.5-(x+y-0.75)*1.1), d, edge)
	c = paint(c, cream, barrel, edge)
	c = paint(c, mix(cream, color.NRGBA{196, 160, 120, 255}, 1), math.Max(barrel, 0.026-ly), edge)
	c = paint(c, gold, nib, edge)
	if !small {
		c = paint(c, black, math.Max(math.Abs(ly)-0.005, math.Max(lx-0.085, 0.012-lx)), edge)
		c = paint(c, black, math.Hypot(lx-0.090, ly)-0.013, edge)
	}
	// Two bands on the barrel, like a noble's bracelet.
	c = paint(c, turquoise, math.Max(barrel, math.Abs(lx-0.185)-0.022), edge)
	c = paint(c, black, math.Max(barrel, math.Abs(lx-0.150)-0.008), edge)
	c = paint(c, black, math.Max(barrel, math.Abs(lx-0.215)-0.008), edge)

	if kind == rounded {
		a := clamp01(0.5 - sdRoundBox(u, v, 0.5, 0.5, 0.49, 0.49, 0.20)/edge)
		c.A = uint8(math.Round(255 * a))
	}
	return c
}

func renderIcon(path string, size int, kind shape) error {
	img := image.NewNRGBA(image.Rect(0, 0, size, size))
	// 3x3 supersampling for crisp anti-aliased edges.
	const ss = 3
	for y := 0; y < size; y++ {
		for x := 0; x < size; x++ {
			var rSum, gSum, bSum, aSum float64
			for sy := 0; sy < ss; sy++ {
				for sx := 0; sx < ss; sx++ {
					u := (float64(x) + (float64(sx)+0.5)/ss) / float64(size)
					v := (float64(y) + (float64(sy)+0.5)/ss) / float64(size)
					p := samplePixel(u, v, kind, size <= 64, 1.0/float64(size))
					a := float64(p.A)
					rSum += float64(p.R) * a
					gSum += float64(p.G) * a
					bSum += float64(p.B) * a
					aSum += a
				}
			}
			n := float64(ss * ss)
			outA := aSum / n
			if outA < 1 {
				img.SetNRGBA(x, y, color.NRGBA{})
			} else {
				img.SetNRGBA(x, y, color.NRGBA{
					R: uint8(math.Round(rSum / aSum)),
					G: uint8(math.Round(gSum / aSum)),
					B: uint8(math.Round(bSum / aSum)),
					A: uint8(math.Round(outA)),
				})
			}
		}
	}
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		return err
	}
	f, err := os.Create(path)
	if err != nil {
		return err
	}
	defer f.Close()
	return png.Encode(f, img)
}

func main() {
	targets := []struct {
		path string
		size int
		kind shape
	}{
		{"web/icons/Icon-192.png", 192, rounded},
		{"web/icons/Icon-512.png", 512, rounded},
		{"web/icons/Icon-maskable-192.png", 192, maskable},
		{"web/icons/Icon-maskable-512.png", 512, maskable},
		{"web/icons/apple-touch-icon.png", 180, bleed},
		{"web/favicon.png", 64, rounded},
	}
	// The iOS app's icons. iOS rounds the corners itself.
	const ios = "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-"
	for name, size := range map[string]int{
		"20x20@1x": 20, "20x20@2x": 40, "20x20@3x": 60,
		"29x29@1x": 29, "29x29@2x": 58, "29x29@3x": 87,
		"40x40@1x": 40, "40x40@2x": 80, "40x40@3x": 120,
		"60x60@2x": 120, "60x60@3x": 180,
		"76x76@1x": 76, "76x76@2x": 152, "83.5x83.5@2x": 167,
		"1024x1024@1x": 1024,
	} {
		targets = append(targets, struct {
			path string
			size int
			kind shape
		}{ios + name + ".png", size, bleed})
	}
	for _, t := range targets {
		if err := renderIcon(t.path, t.size, t.kind); err != nil {
			fmt.Fprintf(os.Stderr, "failed %s: %v\n", t.path, err)
			os.Exit(1)
		}
		fmt.Printf("generated %s (%dx%d)\n", t.path, t.size, t.size)
	}
}
