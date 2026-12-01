// generate_icons.go — Renders Escriba's crisp supersampled PWA icon set
// (warm oak desk + spiral ruled notebook + sapphire ink flourish + brass calligraphy nib)
// using only Go's standard library.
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

func samplePixel(u, v float64, maskable bool) color.NRGBA {
	// Warm oak desk background with gentle diagonal lighting & subtle grain.
	grain := math.Sin(v*42.0+math.Sin(u*11.0)*1.3)*0.03 + math.Sin(v*115.0)*0.012
	vig := 1.0 - 0.22*((u-0.45)*(u-0.45)+(v-0.42)*(v-0.42))*2.0
	baseR := clamp01((0.43 + grain) * vig)
	baseG := clamp01((0.27 + grain*0.7) * vig)
	baseB := clamp01((0.14 + grain*0.4) * vig)
	c := color.NRGBA{uint8(baseR * 255), uint8(baseG * 255), uint8(baseB * 255), 255}

	// Non-maskable icons get a rounded-square squircle silhouette.
	squircleAlpha := 1.0
	if !maskable {
		dCard := sdRoundBox(u, v, 0.5, 0.5, 0.48, 0.48, 0.14)
		if dCard > 0.008 {
			return color.NRGBA{0, 0, 0, 0}
		}
		if dCard > -0.008 {
			squircleAlpha = clamp01((0.008 - dCard) / 0.016)
		}
	}

	// Scale inner artwork neatly into the maskable safe zone when maskable=true.
	scale := 1.0
	if maskable {
		scale = 0.78
	}
	nx := (u-0.5)/scale + 0.5
	ny := (v-0.5)/scale + 0.5

	// Soft notebook drop shadow.
	dShadow := sdRoundBox(nx, ny, 0.535, 0.545, 0.34, 0.39, 0.055)
	if dShadow < 0.06 {
		sh := clamp01((0.06-dShadow)/0.09) * 0.38
		c = blend(c, color.NRGBA{25, 14, 6, uint8(sh * 255)})
	}

	// Royal blue linen cover peeking slightly behind the bottom-right page edge.
	dCover := sdRoundBox(nx, ny, 0.53, 0.53, 0.335, 0.385, 0.05)
	if dCover < 0.006 {
		a := clamp01((0.006 - dCover) / 0.012)
		c = blend(c, color.NRGBA{62, 111, 176, uint8(a * 255)})
	}

	// Cream ruled notebook page.
	dPage := sdRoundBox(nx, ny, 0.505, 0.50, 0.33, 0.38, 0.045)
	if dPage < 0.006 {
		a := clamp01((0.006 - dPage) / 0.012)
		warmth := lerp(1.0, 0.96, ny)
		pageCol := color.NRGBA{uint8(251 * warmth), uint8(245 * warmth), uint8(230 * warmth), uint8(a * 255)}
		c = blend(c, pageCol)

		// Inside page: sky-blue horizontal ruled lines & crimson vertical margin.
		if dPage < -0.005 {
			// Horizontal rules
			for i := 0; i < 7; i++ {
				ry := 0.24 + float64(i)*0.092
				if math.Abs(ny-ry) < 0.0045 {
					c = blend(c, color.NRGBA{138, 178, 224, 155})
				}
			}
			// Vertical red margin line
			if math.Abs(nx-0.29) < 0.0045 {
				c = blend(c, color.NRGBA{214, 96, 96, 175})
			}

			// Handwritten sapphire ink calligraphy flourish ("E" + sweeping baseline)
			ink := color.NRGBA{30, 68, 138, 255}
			dTop := sdSegment(nx, ny, 0.36, 0.31, 0.62, 0.29)
			dMid := sdSegment(nx, ny, 0.38, 0.48, 0.57, 0.465)
			dBot := sdSegment(nx, ny, 0.36, 0.65, 0.65, 0.635)
			dSpine := sdSegment(nx, ny, 0.40, 0.31, 0.36, 0.65)
			// Graceful flourish tail underneath
			dTail := sdSegment(nx, ny, 0.34, 0.72, 0.69, 0.695)

			minInk := math.Min(math.Min(dTop, dMid), math.Min(dBot, dSpine))
			if minInk < 0.029 {
				ia := clamp01((0.029 - minInk) / 0.010)
				c = blend(c, color.NRGBA{ink.R, ink.G, ink.B, uint8(ia * 255)})
			}
			if dTail < 0.014 {
				ia := clamp01((0.014 - dTail) / 0.008)
				c = blend(c, color.NRGBA{62, 111, 176, uint8(ia * 215)})
			}
		}
	}

	// Metallic spiral wire rings along left spine.
	for i := 0; i < 6; i++ {
		ry := 0.22 + float64(i)*0.112
		// Punched hole on page
		dh := math.Hypot(nx-0.215, ny-ry)
		if dh < 0.021 {
			ha := clamp01((0.021 - dh) / 0.006)
			c = blend(c, color.NRGBA{82, 56, 36, uint8(ha * 230)})
		}
		// Steel wire loop
		dw := sdSegment(nx, ny, 0.145, ry-0.010, 0.218, ry)
		if dw < 0.014 {
			wa := clamp01((0.014 - dw) / 0.006)
			hi := clamp01(1.0 - math.Abs(ny-(ry-0.006))/0.012)
			r := uint8(lerp(135, 226, hi))
			g := uint8(lerp(142, 232, hi))
			b := uint8(lerp(154, 240, hi))
			c = blend(c, color.NRGBA{r, g, b, uint8(wa * 255)})
		}
	}

	// Diagonal brass & ebony calligraphy fountain pen nib resting at bottom-right.
	// Rotate point into pen's local frame (tip at 0.65, 0.62 pointing bottom-left).
	tx, ty := nx-0.64, ny-0.62
	ang := -0.78 // ~-45 deg
	ca, sa := math.Cos(ang), math.Sin(ang)
	lx := tx*ca - ty*sa // along pen shaft (+x toward barrel)
	ly := tx*sa + ty*ca // across nib width

	// Golden brass nib triangle (lx in [0, 0.13])
	if lx >= -0.004 && lx <= 0.135 {
		halfW := clamp01(lx/0.12) * 0.052
		if lx > 0.095 {
			halfW *= lerp(1.0, 0.72, (lx-0.095)/0.04)
		}
		dNib := math.Abs(ly) - halfW
		if dNib < 0.006 {
			na := clamp01((0.006 - dNib) / 0.010)
			shade := 0.72 + 0.28*clamp01(1.0-math.Abs(ly+0.012)/0.045)
			nibCol := color.NRGBA{
				uint8(clamp01(0.91*shade) * 255),
				uint8(clamp01(0.73*shade) * 255),
				uint8(clamp01(0.32*shade) * 255),
				uint8(na * 255),
			}
			c = blend(c, nibCol)
			// Slit & breather hole on nib
			if math.Abs(ly) < 0.004 && lx < 0.075 {
				c = blend(c, color.NRGBA{68, 48, 20, 220})
			}
			if math.Hypot(lx-0.075, ly) < 0.010 {
				c = blend(c, color.NRGBA{56, 38, 16, 235})
			}
		}
	}
	// Deep navy/ebony pen barrel (lx in [0.125, 0.42])
	if lx >= 0.12 && lx <= 0.43 {
		dBarrel := math.Abs(ly) - 0.040
		if dBarrel < 0.006 {
			ba := clamp01((0.006 - dBarrel) / 0.010)
			spec := clamp01(1.0 - math.Abs(ly+0.014)/0.025)
			col := color.NRGBA{
				uint8(lerp(28, 78, spec)),
				uint8(lerp(42, 108, spec)),
				uint8(lerp(72, 162, spec)),
				uint8(ba * 255),
			}
			// Gold collar ring at lx ~ 0.135
			if lx >= 0.125 && lx <= 0.148 {
				col = color.NRGBA{228, 184, 84, uint8(ba * 255)}
			}
			c = blend(c, col)
		}
	}

	if !maskable {
		c.A = uint8(math.Round(float64(c.A) * squircleAlpha))
	}
	return c
}

func renderIcon(path string, size int, maskable bool) error {
	img := image.NewNRGBA(image.Rect(0, 0, size, size))
	// 2x2 supersampling for crisp anti-aliased edges.
	const ss = 2
	for y := 0; y < size; y++ {
		for x := 0; x < size; x++ {
			var rSum, gSum, bSum, aSum float64
			for sy := 0; sy < ss; sy++ {
				for sx := 0; sx < ss; sx++ {
					u := (float64(x) + (float64(sx)+0.5)/ss) / float64(size)
					v := (float64(y) + (float64(sy)+0.5)/ss) / float64(size)
					p := samplePixel(u, v, maskable)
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
		path     string
		size     int
		maskable bool
	}{
		{"web/icons/Icon-192.png", 192, false},
		{"web/icons/Icon-512.png", 512, false},
		{"web/icons/Icon-maskable-192.png", 192, true},
		{"web/icons/Icon-maskable-512.png", 512, true},
		{"web/favicon.png", 64, false},
	}
	for _, t := range targets {
		if err := renderIcon(t.path, t.size, t.maskable); err != nil {
			fmt.Fprintf(os.Stderr, "failed %s: %v\n", t.path, err)
			os.Exit(1)
		}
		fmt.Printf("generated %s (%dx%d maskable=%v)\n", t.path, t.size, t.size, t.maskable)
	}
}
