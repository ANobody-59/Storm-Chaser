import cairocffi as cairo, math, sys
S=int(sys.argv[2]) if len(sys.argv)>2 else 128
surf=cairo.ImageSurface(cairo.FORMAT_ARGB32,S,S); c=cairo.Context(surf)
c.scale(S/128,S/128)
c.set_source_rgb(0x5E/255,0x35/255,0xB1/255); c.paint()   # storm purple ground
c.set_source_rgb(1,1,1)
cx=cy=64
c.translate(64,64); c.scale(0.82,0.82); c.translate(-64,-64)
# Hurricane symbol: centre ring + two swept arms
c.set_line_width(11); c.arc(cx,cy,17,0,2*math.pi); c.stroke()
for rot in (0, math.pi):
    c.save(); c.translate(cx,cy); c.rotate(rot)
    # arm: filled crescent sweeping from the ring outwards
    c.move_to(0,-17-5.5)
    c.curve_to(-14,-44, -36,-48, -50,-38)
    c.curve_to(-38,-36, -22,-30, -17,-8)
    c.close_path(); c.fill()
    c.restore()
surf.write_to_png(sys.argv[1])
