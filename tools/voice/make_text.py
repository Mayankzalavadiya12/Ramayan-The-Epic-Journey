"""Writes localization/story.csv from story.py. Godot turns it into translations."""
import csv,os; from story import LINES
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../localization/story.csv')
with open(P,'w',newline='',encoding='utf-8') as f:
    w=csv.writer(f,lineterminator='\n'); w.writerow(['keys','en','hi']); [w.writerow([i,en,hi]) for i,_,en,hi in LINES]
