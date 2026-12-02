import sys, json
from lupa import lua51
from PIL import Image, ImageDraw, ImageFont
L = lua51.LuaRuntime(unpack_returned_tuples=True)
ns = L.table()
src = open(''+__import__('sys').argv[1]+'/Layout.lua').read()
L.eval("function(s, ns) local f = assert(loadstring(s)); f('FreeUI', ns) end")(src, ns)
SCREENS = [("16:9 1080p",1920,1080),("16:9 1440p",2560,1440),("16:10 1200p",1920,1200),("16:10 1600p",2560,1600),
           ("21:9 1080p",2560,1080),("21:9 1440p",3440,1440),("32:9 1080p",3840,1080),("32:9 1440p",5120,1440)]
font = ImageFont.load_default()
for chat in ("tabs","side"):
  for name,W,H in SCREENS:
    out, left, o = ns.ComputeLayout(W, H, L.table_from({"chat": chat}))
    S = 1000 / W
    im = Image.new("RGB", (1000, int(H*S)+1), (22,24,28)); d = ImageDraw.Draw(im)
    mv = []
    for k, v in out.items():
        r = v.rect; x0 = (r[1]-r[3]/2+W/2)*S; y0 = (H/2-(r[2]+r[4]/2))*S
        col = (90,140,220) if not v.moved else (230,140,60)
        if k.startswith("MT:") or k=="FT:meter": col = (60,190,140) if not v.moved else (230,140,60)
        d.rectangle([x0,y0,x0+r[3]*S,y0+r[4]*S], outline=col)
        d.text((x0+2,y0+1), v.label, fill=(220,220,225), font=font)
        if v.moved: mv.append(f"{k}{tuple(v.moved.values())}")
    lv = list(left.values())
    pass
    print(f"{chat:4} {name:12} {o.row}/{o.chat} overlaps={len(lv)} {lv[:3]} moved={mv}")
