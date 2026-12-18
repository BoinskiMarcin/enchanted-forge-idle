class_name PremiumConfig
extends Resource
## Konfiguracja zakładki Premium (data/premium/premium_config.tres).

## Ikona złotej monety (zakładka Premium). Bez grafiki moneta jest rysowana w kodzie.
@export var coin_icon: Texture2D
## Złote monety za PIERWSZE pokonanie każdego bossa.
@export var boss_reward: int = 10
## Paczki pokazowego sklepu (ilość monet; bez cen – przycisk po prostu dodaje monety).
@export var shop_packs: PackedInt32Array = PackedInt32Array([50, 100, 500])
## Kolejność = kolejność kafelków w danej sekcji.
@export var upgrades: Array = [] ## elementy: PremiumUpgrade
