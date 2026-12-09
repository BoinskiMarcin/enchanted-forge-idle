extends Node
## Udostępnia pliki konfiguracji z data/config/. Sam nie zawiera żadnych liczb.

const COMBAT_CONFIG_PATH := "res://data/config/combat_config.tres"
const ITEM_CONFIG_PATH := "res://data/config/item_config.tres"
const PREMIUM_CONFIG_PATH := "res://data/premium/premium_config.tres"

var combat: CombatConfig = load(COMBAT_CONFIG_PATH)
var items: ItemConfig = load(ITEM_CONFIG_PATH)
var premium: PremiumConfig = load(PREMIUM_CONFIG_PATH)
