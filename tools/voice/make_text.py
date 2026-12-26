"""Writes localization/story.csv from story.py. Godot turns it into translations."""
import csv,os; from story import LINES
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../localization/story.csv')
with open(P,'w',newline='',encoding='utf-8') as f:
    w=csv.writer(f,lineterminator='\n'); w.writerow(['keys','en','hi']); [w.writerow([i,en,hi]) for i,_,en,hi in LINES]

import story_5_6; story_5_6.write_json()
# Titles and goals of those chapters, for localization/ui.csv.
U=os.path.join(os.path.dirname(P),'ui.csv')
rows=list(csv.reader(open(U,encoding='utf-8'))); have={r[0] for r in rows}
for c in story_5_6.DATA.values():
    for m in c['missions']:
        for key,hi in [(m['title'],m['hi'])]+[(g['text'],g['hi']) for g in m['goals']]:
            if key not in have: rows.append([key,hi]); have.add(key)
csv.writer(open(U,'w',encoding='utf-8',newline=''),lineterminator='\n').writerows(rows)
