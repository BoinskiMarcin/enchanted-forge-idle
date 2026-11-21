# Wygląd UI (przyciski, panele, sloty, czcionka)

Całym wyglądem steruje motyw `ui_theme.tres` (podpięty globalnie: Project Settings > GUI > Theme > Custom).
Scen nie trzeba edytować – zmiana motywu zmienia całą grę. Otwórz motyw dwuklikiem; panel Theme jest na dole edytora.

## Warianty stylów (Type Variations)
| Wariant | Gdzie używany | Grafika |
|---|---|---|
| `TabButton` | przyciski zakładek (pole `button_style` w `data/tabs/*.tres`) | `buttons/tab_red.png` |
| `PremiumButton` | zakładka Premium | `buttons/tab_gold.png` |
| `ActionButton` | Fight boss, Craft, Upgrade | `buttons/action_blue.png` (hover: `action_red.png`) |
| `ItemSlotPanel` | sloty ekwipunku i plecaka | `inventory-slot.png` |
| `TranslucentPanel` | półprzezroczyste tło pasków i paneli (walka, kuźnia) | StyleBoxFlat – kolor/przezroczystość w `bg_color` |

- Hover / zaznaczenie / wyłączenie robią modulacje koloru tej samej grafiki (`modulate_color` w stylach).
- Rozmiar ikon zakładek: stała `icon_max_width` w wariancie `TabButton` (domyślnie 32).
- StyleBoxTexture nie skaluje grafiki – dlatego w `buttons/` leżą pomniejszone kopie oryginałów.
  Oryginały (`action-button1.png` itd.) zostają jako źródła.
- Nowy wariant: w motywie dodaj typ (np. `MyButton`, base `Button`), a w scenie ustaw `Theme Type Variation`.
- Tło zakładki (np. kuźnia): pole `background` w `data/tabs/*.tres`.
