"""Contact sheet of screenshots: python tools/sheet.py out name name ..."""
import sys; from PIL import Image
ns=sys.argv[2:]; W,H=800,450; im=Image.new('RGB',(W*2,H*((len(ns)+1)//2)))
for i,n in enumerate(ns): im.paste(Image.open(f'shots/{n}.png').convert('RGB').resize((W,H),3),((i%2)*W,(i//2)*H))
im.save(f'shots/{sys.argv[1]}.png')
