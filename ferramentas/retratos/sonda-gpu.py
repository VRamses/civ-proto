import bpy
import sys

print("blender", bpy.app.version_string)

prefs = bpy.context.preferences.addons["cycles"].preferences
for tipo in ("HIP", "OPTIX", "CUDA", "ONEAPI", "METAL"):
    try:
        prefs.compute_device_type = tipo
    except Exception as erro:
        print("tipo", tipo, "recusado:", erro)
        continue
    try:
        prefs.get_devices()
    except Exception as erro:
        print("get_devices", tipo, "falhou:", erro)
        continue
    nomes = [(d.name, d.type) for d in prefs.devices]
    print("tipo", tipo, "dispositivos", nomes)

print("pede login", sys.argv[-1] if sys.argv else "")
