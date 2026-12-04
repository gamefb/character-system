class_name StatPreset
extends Resource
## A [Resource] that holds an array of [Stat].
##
## Used to create archtypes of different units that require different
## [Stat]. For example: all players must have health and speed.

@export var stats: Array[Stat]
