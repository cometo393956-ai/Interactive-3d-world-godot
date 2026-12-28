class_name ExamConfig
extends Resource
## How Miss Lucy grades Alex. Edit data/config/exam.tres.

@export_group("Points")
## For accuracy: all of them for this share of hits, less for less.
@export var accuracy_points := 60.0
@export_range(0.0, 1.0) var full_accuracy := 0.75
## For the health the house had left at each dawn.
@export var house_points := 20.0
## For never dying. Each time he had to try again costs some of them.
@export var life_points := 20.0
@export var points_per_death := 10.0
## For each of the five lost pages he finds.
@export var points_per_page := 1
## The grade never goes above this.
@export var most_points := 100

@export_group("Her words")
## Above this she claps; from the second on she is content.
@export var excellent_above := 90
@export var good_from := 70
@export var excellent := "Excellent!"
@export var good := "Well done."
@export var passed := "You passed, but keep practising."
