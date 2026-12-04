"""Generates Android vector drawables for the in-call screen from lib/icons/icon_data.dart."""
import re, os, sys
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = open(os.path.join(root, 'lib/icons/icon_data.dart'), encoding='utf-8').read()
icons = dict(re.findall(r"'(\w+)':\s*'([^']*)'", src))
out = os.path.join(root, 'android_overlay/app/src/main/res/drawable')
os.makedirs(out, exist_ok=True)
want = {'mic': 'ic_mic', 'micOff': 'ic_mic_off', 'speaker': 'ic_speaker', 'bluetooth': 'ic_bluetooth',
        'pause': 'ic_pause', 'record': 'ic_record', 'stop': 'ic_stop', 'keypad': 'ic_keypad', 'plus': 'ic_plus',
        'phone': 'ic_phone', 'phoneOff': 'ic_phone_off', 'userPlus': 'ic_user_plus'}
def f(v): return ('%g' % round(v, 3))
def convert(d):
    stroke, fill = [], []
    for seg in re.findall(r'[A-Za-z][^A-Za-z]*', d):
        c, rest = seg[0], seg[1:]
        nums = [float(x) for x in re.findall(r'-?(?:\d+\.?\d*|\.\d+)', rest)]
        if c in 'OD':
            cx, cy, r = nums
            s = 'M%s,%s a%s,%s 0 1,0 %s,0 a%s,%s 0 1,0 %s,0' % (f(cx - r), f(cy), f(r), f(r), f(2 * r), f(r), f(r), f(-2 * r))
            (stroke if c == 'O' else fill).append(s)
        elif c == 'R':
            x, y, w, h, r = nums
            stroke.append('M%s,%s h%s a%s,%s 0 0 1 %s,%s v%s a%s,%s 0 0 1 %s,%s h%s a%s,%s 0 0 1 %s,%s v%s a%s,%s 0 0 1 %s,%s z' % (
                f(x + r), f(y), f(w - 2 * r), f(r), f(r), f(r), f(r), f(h - 2 * r), f(r), f(r), f(-r), f(r),
                f(-(w - 2 * r)), f(r), f(r), f(-r), f(-r), f(-(h - 2 * r)), f(r), f(r), f(r), f(-r)))
        else:
            stroke.append(seg.strip())
    return ' '.join(stroke), ' '.join(fill)
for key, fname in want.items():
    s, fl = convert(icons[key])
    xml = ['<?xml version="1.0" encoding="utf-8"?>',
           '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="30dp" android:height="30dp" android:viewportWidth="24" android:viewportHeight="24">']
    if s: xml.append('  <path android:pathData="%s" android:strokeColor="#FFFFFFFF" android:strokeWidth="1.8" android:strokeLineCap="round" android:strokeLineJoin="round" android:fillColor="#00000000"/>' % s)
    if fl: xml.append('  <path android:pathData="%s" android:fillColor="#FFFFFFFF"/>' % fl)
    xml.append('</vector>')
    open(os.path.join(out, fname + '.xml'), 'w').write('\n'.join(xml) + '\n')
print('generated', len(want))
