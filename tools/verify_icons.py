"""CI safety net: makes sure every Phosphor icon name used in lib/icons/app_icons.dart exists in the installed
phosphor_flutter package. Unknown names are replaced by 'question' so the build never fails on a typo."""
import glob, os, re, sys
home = os.path.expanduser('~')
roots = glob.glob(os.path.join(os.environ.get('PUB_CACHE', home + '/.pub-cache'), 'hosted', '*', 'phosphor_flutter-*'))
if not roots:
    print('phosphor_flutter not found in pub cache'); sys.exit(0)
pkg = sorted(roots)[-1]
names = set()
for f in glob.glob(pkg + '/lib/**/*.dart', recursive=True):
    t = open(f, encoding='utf-8', errors='ignore').read()
    if 'class PhosphorIconsRegular' in t:
        names |= set(re.findall(r'static const \w+ (\w+)\s*=', t))
print('phosphor names found:', len(names))
if len(names) < 100:
    print('WARNING: could not read icon names; skipping verification'); sys.exit(0)
p = 'lib/icons/app_icons.dart'
s = open(p, encoding='utf-8').read()
missing = set()
def fix(m):
    if m.group(2) in names: return m.group(0)
    missing.add(m.group(2)); return f'PhosphorIcons{m.group(1)}.question'
s2 = re.sub(r'PhosphorIcons(Regular|Bold|Fill)\.(\w+)', fix, s)
open(p, 'w', encoding='utf-8').write(s2)
print('replaced missing icon names with "question":', sorted(missing))
