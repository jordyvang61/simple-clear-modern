"""Snaps the solar icons to the 64 colours those screens can show: python solar.py <app folder>"""
import sys,glob
from PIL import Image
for w in (280,260,240,218):
    for f in glob.glob(f'{sys.argv[1]}/resources-round-{w}x{w}/drawables/*.png'):
        Image.open(f).convert('RGB').point(lambda v:round(v/85)*85).save(f,optimize=True)
