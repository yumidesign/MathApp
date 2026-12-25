# oomi — The Lost Worlds: нова концепція

Гілка `exp-lost-worlds`. Перша концепція заморожена в `oomi-concept-1-stable` і `oomi-concept-1-latest`; її екрани ще є в коді й відкриваються через `?preview=old` або `?preview=map`.

## Що вже є: Home v1.1

| Файл | Що всередині |
|---|---|
| `lib/lost_worlds/tokens.dart` | кольори, відступи, радіуси, типографіка, тривалості (розділи 27 і 29 специфікації) |
| `lib/lost_worlds/incubation.dart` | модель: п'ять станів, незалежні таймери, збереження |
| `lib/lost_worlds/worlds.dart` | біоми: місце яйця, істота, тривалість, стиль вилуплення |
| `lib/lost_worlds/egg_view.dart` | `EggView`, `EggProgressPill`, `EggProgressBar`, `ReadyIndicator` |
| `lib/lost_worlds/hatching.dart` | сцена вилуплення на 7 секунд |
| `lib/lost_worlds/home_screen.dart` | планета, камера, верхня й нижня панелі |
| `tools/home_world/` | сцена планети в Blender і нарізка шарів |

- Прогрес рахується від часу старту, тому триває й при закритій апці. Переведення годинника назад його не скасовує.
- Яйце на 100 % чекає дотику без обмеження часу й ніколи не вилуплюється саме.
- Один `progress` від 0 до 1 керує кригою, світлом, тріщинами й виглядом біому (`EggLook`).
- Режим «зменшити рух» прибирає політ камери, погойдування й сцену.
- Перевірка станів: `?eggs=.1,.6,1` (Tetra, Triomi, Deca), нічого не зберігає.
- `kPreviewTools` у `home_screen.dart` показує кнопки «Demo +25%» і «Od nowa». Вимкнути перед тим, як дати апку дитині.

## Новий рендер планети

```
pip install bpy numpy pillow scipy
for s in frozen awake bloom; do python tools/home_world/render.py $s out/$s.png 1290 36; done
python tools/home_world/pieces.py out
python tools/home_world/slice.py out <папка з pet_*.png 1024px> assets/lost_worlds
```

Координати з `out/layout.json` переносяться у `worlds.dart`.

## Припущення, які треба підтвердити

- Де Home v1.1 і розділ 17 розходяться, діє v1.1: без догляду, прискорень і окремого екрана.
- Пари «планета — істота»: Tetra і кришталевий дракон, Deca і сонячний лис, Triomi і зоряне створіння. Взято істот, які вже намальовані.
- Тривалості 30 хв, 2 год і 6 год експериментальні.
- Orion поки з першої концепції (обидва ока бірюзові). Малюнка v3.1 з синім і фіолетовим оком у проєкті немає.
- Аватар у кутку вирізано з макета, це тимчасова картинка.
