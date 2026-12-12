from pathlib import Path
import ast
p = Path(__file__).parent / 'scripts' / 'moves.gd'
s = p.read_text()
poses = ast.literal_eval(s.split('const POSES = ')[1].split('\n# Data:')[0])
moves = ast.literal_eval(s.split('const MOVES = ')[1].split('\nstatic func')[0])
assert all(len(v) == 23 for v in poses.values())
assert all(len(v) == 10 for v in moves.values())
assert all(0 <= v[1] <= v[2] <= v[0] and all(n in poses for n in v[3]) for v in moves.values())
for f in (p.parent).glob('*.gd'):
    for path in __import__('re').findall(r'(?:preload|load)\("res://([^"+]+)"\)', f.read_text()):
        assert (p.parent.parent / path).exists(), (f, path)
print(f'{len(poses)} poses, {len(moves)} moves: structural data checks passed (not an engine test).')
