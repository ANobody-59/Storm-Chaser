import cairocffi as cairo, math, sys
S=int(sys.argv[2]); s=cairo.ImageSurface(cairo.FORMAT_ARGB32,S,S); c=cairo.Context(s); c.scale(S/128,S/128)
def rr(x,y,w,h,r):
    c.new_sub_path(); c.arc(x+w-r,y+r,r,-math.pi/2,0); c.arc(x+w-r,y+h-r,r,0,math.pi/2); c.arc(x+r,y+h-r,r,math.pi/2,math.pi); c.arc(x+r,y+r,r,math.pi,3*math.pi/2); c.close_path()
rr(2,2,124,124,30); g=cairo.LinearGradient(0,0,0,128); g.add_color_stop_rgb(0,0.05,0.14,0.20); g.add_color_stop_rgb(1,0.02,0.06,0.10); c.set_source(g); c.fill()
c.save(); rr(2,2,124,124,30); c.clip()
cx,cy=64,64
# storm blob: concentric NWS colours, offset
for r,col in [(40,(0.10,0.70,0.30)),(30,(0.95,0.85,0.15)),(21,(1.0,0.50,0.10)),(13,(0.92,0.12,0.15)),(7,(0.85,0.20,0.85))]:
    c.arc(76,52,r,0,2*math.pi); c.set_source_rgba(*col,0.95); c.fill()
c.arc(76,52,3,0,2*math.pi); c.set_source_rgb(0.03,0.08,0.12); c.fill()
# rings
c.set_source_rgba(0.6,1,0.8,0.35); c.set_line_width(2)
for r in (20,38,54): c.arc(cx,cy,r,0,2*math.pi); c.stroke()
# sweep
g=cairo.RadialGradient(cx,cy,0,cx,cy,58); g.add_color_stop_rgba(0,0.5,1,0.7,0.0); g.add_color_stop_rgba(1,0.5,1,0.7,0.35)
c.move_to(cx,cy); c.arc(cx,cy,58,-math.pi/2-0.9,-math.pi/2); c.close_path(); c.set_source(g); c.fill()
c.move_to(cx,cy); c.line_to(cx,cy-58); c.set_source_rgba(0.7,1,0.85,0.9); c.set_line_width(3); c.stroke()
c.restore()
c.arc(cx,cy,4.5,0,2*math.pi); c.set_source_rgb(1,1,1); c.fill()
s.write_to_png(sys.argv[1])
