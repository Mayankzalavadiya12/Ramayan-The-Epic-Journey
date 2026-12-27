class_name CrowdLook
extends Resource
## A warrior made light enough to draw by the hundred: the real character with
## fewer points, and every pose of his fighting stored in two pictures. A row is
## a frame, a column is a point. Made by tools/bake_crowd.gd.

@export var mesh: ArrayMesh
@export var points: Image
@export var normals: Image
## Name of a movement -> Vector2i(first frame, number of frames).
@export var clips := {}
