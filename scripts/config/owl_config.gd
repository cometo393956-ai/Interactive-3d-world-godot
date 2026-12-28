class_name OwlConfig
extends Resource
## The talking owl: his words and the daily tasks. Edit data/config/owl.tres.

@export var owl_name := "Bartholomew"
@export var tasks: Array[TaskConfig] = []
@export var task_xp := 100
@export var task_coins := 40
## What he says on the morning of day 1, 2, 3...
@export_multiline var mornings: Array[String] = []
## In Free Roam, and when he has nothing new to say.
@export_multiline var chatter: Array[String] = []
@export_multiline var done: Array[String] = []
@export_multiline var missed: Array[String] = []
## Seconds after 06:00 until he speaks.
@export var speaks_after := 2.5
