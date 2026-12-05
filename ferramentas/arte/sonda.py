from PIL import Image
im = Image.open(r"ferramentas/arte/saidas/hud_nova_vila.png").convert("RGB")
# first notice box left edge around x=1224, y=80..128
for y in (84, 100, 120):
    row = [im.getpixel((x, y)) for x in range(1218, 1240)]
    print(y, [("#%02X%02X%02X" % p) for p in row])
print("bar bg", "#%02X%02X%02X" % im.getpixel((700, 30)))
print("placa", "#%02X%02X%02X" % im.getpixel((60, 30)))
print("barra baixo", [("#%02X%02X%02X" % im.getpixel((700, y))) for y in range(50, 60)])
print("cartao pesq", "#%02X%02X%02X" % im.getpixel((300, 100)))
print("ghost borda", [("#%02X%02X%02X" % im.getpixel((x, 186))) for x in range(28, 40)])