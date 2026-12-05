# Соответствие ТЗ: игровой процесс

Где реализован каждый пункт и как его проверить. Автотесты запускаются командой из README.

| № | Требование | Где | Как проверено |
|---|---|---|---|
| 1 | Поле 20 × 25 клеток | `scripts/game/grid.gd` | `test_grid: test_field_size_matches_spec` |
| 1 | Нет препятствий в радиусе 2 клеток от змеи | `field.gd: _fits` | `test_field: test_no_obstacles_near_snake` |
| 1 | Лужа — 1 клетка, зазор 1 | `field.gd: _place_puddle`, `GAP` | `test_shapes`, `test_gaps_between_unlinked_obstacles` |
| 1 | Река 2–7 клеток по прямой, зазор 2 (кроме озёр) | `field.gd: _place_lone_river` | `test_shapes`, `test_gaps_between_unlinked_obstacles` |
| 1 | Озеро 2×2…4×4, отдельно с зазором 3 или с шансом 50% на конце реки | `field.gd: _place_lake`, `_place_lake_with_river` | `test_shapes`, `test_lake_rivers_touch_and_are_not_opposite` |
| 1 | У озера реки максимум с двух не противоположных сторон | `field.gd: _attach_river_to_lake` | `test_lake_rivers_touch_and_are_not_opposite` |
| 1 | Не больше 160 клеток препятствий | `field.gd: MAX_CELLS`, `_budget` | `test_total_cells_limit` |
| 1 | Количество луж/рек/озёр и рост максимума с уровнем | `field.gd: *_COUNT`, `max_count` | `test_object_counts_follow_level_limits`, `test_level_maximums_grow_by_spec` |
| 2 | Шансы добычи 70/10/5/6/3/6 | `prey.gd: CHANCES` | `test_prey: test_chances_match_spec` |
| 2 | Яблоко после яда или глаза и предпоследним, карта последней | `prey.gd: next_kind` | `test_last_is_map_and_penultimate_is_apple`, `test_apple_after_poison_or_eye` |
| 2 | Батарейка: +50% скорости на 3 добычи, на новый уровень не переносится | `game.gd: _eat`, `_step_time`, `_start_level` | `test_game: test_default_speed_is_five_steps_per_second`, `test_battery_does_not_carry_over_to_next_level` |
| 2 | Канистра: новая лужа, не больше 3 за уровень | `game.gd: _eat`, `field.gd: add_puddle` | `test_canister_puddle_follows_rules`, `test_no_more_than_three_canisters` |
| 2 | Яд инвертирует управление до яблока | `game.gd: _eat`, `_unhandled_input` | вручную |
| 2 | Бургер +5, при длине больше 40 — +2 | `prey.gd: burger_growth` | `test_burger_growth` |
| 2 | Глаз: видно 2 клетки вокруг головы и добычу, снимается яблоком | `board_view.gd: _draw_veil` | снимок экрана, вручную |
| 2 | Добыча в достижимой свободной клетке, не в окружении 3 препятствий | `prey.gd: pick_cell` | `test_cell_is_free_reachable_and_not_in_pocket`, `test_unreachable_area_is_skipped` |
| 2 | Нужно добычи: 10–15 на 1 уровне, +5 к минимуму и +10 к максимуму, не больше 50 | `prey.gd: required_for_level` | `test_required_count_by_level` |
| 3 | Длина 3, +1 за добычу, ползёт сама, WASD, только повороты | `snake.gd`, `game.gd` | `test_snake: *` |
| 4 | Карта: пауза 3 с, затемнение, сообщение, новое поле, змея 3 клетки в центре вправо | `game.gd: _begin_level_change`, `_start_level` | `test_game: test_new_level_resets_snake_to_center`, снимок экрана |
| 5 | Кнопка паузы сверху, окно «Пауза» / «Продолжить» / «Выйти», отсчёт 3 с | `game.tscn`, `game.gd` | снимок экрана |
| 6 | Счёт над полем, +1 за добычу | `game.tscn: ScoreLabel`, `game.gd: _eat` | снимок экрана |
| 7 | Смерть от препятствия или своего тела, затемнение, итог, «Заново» / «Выйти», новый рекорд сохраняется | `game.gd: _step`, `_game_over`, `scripts/records.gd` | `test_records: *`, снимок экрана |

## Допущения

Места, где ТЗ можно понять по-разному. Решение принято и записано здесь, чтобы его можно было обсудить.

1. **Расстояние N клеток** — это N пустых клеток между препятствиями. Если встречаются разные виды, действует большее требование (лужа рядом с озером — 3 клетки).
2. **Поле замкнуто:** через край змея проползает на другую сторону (так написано и на экране правил). Поэтому расстояния тоже считаются через край.
3. **Количество добычи на уровень включает карту.** Карта — последняя добыча, яблоко — предпоследняя.
4. **«Вокруг добычи не может быть 3 препятствия»** — считаются 4 соседние клетки (сверху, снизу, слева, справа). Три препятствия вокруг — это тупик.
5. **Бургер** даёт +5 клеток вместо обычной +1, а не в дополнение к ней.
6. **Эффекты добычи не переходят на новый уровень**: ускорение от батарейки снимается вместе со сменой поля. Яд и глаз к этому моменту и так сняты: предпоследняя добыча — яблоко.
10. **Скорость змеи** в ТЗ не указана: 5 клеток в секунду. Меняется в инспекторе узла `Game` (свойство `Steps Per Second`).
7. **Счёт** показан как «Счёт: N».
8. **Esc** тоже открывает паузу. Это сверх ТЗ, кнопка паузы работает как требуется.
9. Над полем, кроме счёта, показаны уровень и прогресс «Добыча: N/M». Это сверх ТЗ.
