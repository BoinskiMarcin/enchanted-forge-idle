class_name ZoneDefinition
extends Resource
## Strefa = levels_per_zone kolejnych poziomów. Wskazuje potwory i bossa.

@export var id: String
@export var display_name: String
## Zwykłe potwory strefy (MonsterDefinition). Nietypowana tablica, bo tak ładuje się
## bez problemów z ręcznie edytowanych plików .tres.
@export var monsters: Array = []
@export var boss: MonsterDefinition
