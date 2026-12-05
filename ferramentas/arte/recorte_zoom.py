from PIL import Image
src = Image.open(r"ferramentas/arte/saidas/hud_nova_vila.png")
for box, nome, f in (((0,60,400,240),"zoom_pesquisa.png",2),((0,0,760,56),"zoom_barra.png",2)):
    c = src.crop(box); c = c.resize((c.width*f, c.height*f), Image.NEAREST)
    c.save(r"ferramentas/arte/saidas/%s" % nome)
print("ok")