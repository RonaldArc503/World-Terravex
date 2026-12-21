extends Resource

# Dense pose lookup. Keep only one copy of each distinct 32x32 image.
const KITS:=[0,1,4,8,18,19,22,26]
const COLUMNS:=64
const POSES:=110
@export var tiles:PackedInt32Array
@export var pixels:Image
@export var dyes:Image
