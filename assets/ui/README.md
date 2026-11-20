# Wygląd UI (przyciski, panele, tło, czcionka)

Cały wygląd steruje motyw `ui_theme.tres` (podpięty globalnie: Project Settings > GUI > Theme > Custom).
Scen nie trzeba edytować – zmiana motywu zmienia całą grę.

1. Otwórz `assets/ui/ui_theme.tres` (dwuklik), na dole edytora pojawi się panel Theme.
2. `+` przy typie > dodaj typ `Button`. Dla stylów `normal`, `hover`, `pressed`, `disabled`, `focus`
   dodaj `StyleBoxTexture` i wskaż grafikę przycisku.
3. W StyleBoxTexture ustaw marginesy 9-slice (Texture Margins), żeby przycisk rozciągał się bez deformacji.
4. To samo dla typu `PanelContainer` (styl `panel`) – tło paneli, w tym paska ekwipunku, i `ProgressBar`
   (`background`, `fill`) – paski HP.
5. Czcionka: Default Font w motywie.

Pliki grafik UI trzymaj w tym folderze (`assets/ui/`).
