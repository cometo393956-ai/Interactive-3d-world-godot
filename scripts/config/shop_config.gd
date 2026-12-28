class_name ShopConfig
extends Resource
## What Elira sells and what she says. Edit data/config/shop.tres.

@export var guns: Array[GunConfig] = []
## Coins for the first and the second upgrade of a gun.
@export var upgrade_prices: Array[int] = [75, 150]
@export var sells_upgrades := false

@export_group("Words")
@export var greetings: Array[String] = []
@export var thanks: Array[String] = []
@export var too_poor := "Come back with more coins, dear. The monsters carry plenty."
