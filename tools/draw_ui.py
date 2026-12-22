import cairocffi as cairo, math
OUT="scripts/storm_chaser_assets/"  # run from the repo root
def rr(c,x,y,w,h,r):
    c.new_sub_path(); c.arc(x+w-r,y+r,r,-math.pi/2,0); c.arc(x+w-r,y+h-r,r,0,math.pi/2)
    c.arc(x+r,y+h-r,r,math.pi/2,math.pi); c.arc(x+r,y+r,r,math.pi,3*math.pi/2); c.close_path()
def sunset(x0,y0,x1,y1):
    g=cairo.LinearGradient(x0,y0,x1,y1)
    g.add_color_stop_rgb(0.0,1.00,0.42,0.21)   # orange
    g.add_color_stop_rgb(0.5,1.00,0.20,0.48)   # hot pink
    g.add_color_stop_rgb(1.0,0.56,0.25,1.00)   # violet
    return g
def surf(w,h): s=cairo.ImageSurface(cairo.FORMAT_ARGB32,w,h); return s,cairo.Context(s)

# header card 880x150 (drawn at 440x75)
s,c=surf(880,150)
rr(c,4,4,872,142,26); c.set_source_rgba(0.04,0.04,0.08,0.78); c.fill()
g=cairo.LinearGradient(0,4,0,80); g.add_color_stop_rgba(0,1,1,1,0.10); g.add_color_stop_rgba(1,1,1,1,0)
rr(c,4,4,872,142,26); c.set_source(g); c.fill()
c.save(); rr(c,4,4,872,142,26); c.clip(); c.rectangle(4,4,10,142); c.set_source(sunset(0,4,0,146)); c.fill(); c.restore()
rr(c,4,4,872,142,26); c.set_source_rgba(1,1,1,0.10); c.set_line_width(2); c.stroke()
s.write_to_png(OUT+"card.png")

# toast card 720x100 (drawn at 360x50)
s,c=surf(720,100)
rr(c,3,3,714,94,20); c.set_source_rgba(0.04,0.04,0.08,0.82); c.fill()
c.save(); rr(c,3,3,714,94,20); c.clip(); c.rectangle(3,3,8,94); c.set_source(sunset(0,3,0,97)); c.fill(); c.restore()
rr(c,3,3,714,94,20); c.set_source_rgba(1,1,1,0.10); c.set_line_width(2); c.stroke()
s.write_to_png(OUT+"toast.png")

# sunset bar 512x16
s,c=surf(512,16); rr(c,0,0,512,16,8); c.set_source(sunset(0,0,512,0)); c.fill(); s.write_to_png(OUT+"bar.png")
# dim track
s,c=surf(512,16); rr(c,0,0,512,16,8); c.set_source_rgba(1,1,1,0.12); c.fill(); s.write_to_png(OUT+"bar_track.png")

# LIVE pill 120x44
s,c=surf(120,44); rr(c,1,1,118,42,10)
g=cairo.LinearGradient(0,0,120,0); g.add_color_stop_rgb(0,1.0,0.16,0.28); g.add_color_stop_rgb(1,0.86,0.05,0.30); c.set_source(g); c.fill()
s.write_to_png(OUT+"live.png")

# camera-lens badge 128 (original design, not Rockstar's logo)
s,c=surf(128,128)
rr(c,2,2,124,124,34); c.set_source(sunset(0,0,128,128)); c.fill()
c.set_source_rgb(1,1,1)
rr(c,26,40,76,54,12); c.fill()               # camera body
rr(c,46,30,26,14,5); c.fill()                 # viewfinder bump
c.set_source(sunset(0,0,128,128)); c.arc(64,67,18,0,2*math.pi); c.fill()
c.set_source_rgb(1,1,1); c.arc(64,67,11,0,2*math.pi); c.fill()
c.set_source(sunset(0,0,128,128)); c.arc(64,67,6,0,2*math.pi); c.fill()
c.set_source_rgb(1,1,1); c.arc(88,50,3.5,0,2*math.pi); c.fill()
s.write_to_png(OUT+"badge.png")

# eye 64
s,c=surf(64,64); c.set_source_rgb(1,1,1)
c.move_to(4,32); c.curve_to(16,12,48,12,60,32); c.curve_to(48,52,16,52,4,32); c.close_path(); c.fill()
c.set_operator(cairo.OPERATOR_CLEAR); c.arc(32,32,11,0,2*math.pi); c.fill()
c.set_operator(cairo.OPERATOR_OVER); c.arc(32,32,6,0,2*math.pi); c.fill()
s.write_to_png(OUT+"eye.png")
print("ok")
