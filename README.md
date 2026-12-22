# Лабораторні роботи з дисципліни «Стек технологій програмування»

**Мова програмування:** Ruby

## Інформація про студента

- **Студент:** Бондаренко Єгор Андрійович
- **Група:** КС-31
- **Навчальний рік:** 2026–2027
- **Мова програмування:** Ruby

## Про репозиторій

Цей репозиторій (`tech-stack-ruby-tasks`) містить лабораторні та практичні роботи, виконані в межах дисципліни «Стек технологій програмування».

Кожна робота розміщується в окремій директорії з власним `README.md`.

## Прогрес виконання

| № | Назва роботи | Статус | Посилання |
|---|---|---|---|
| 1 | Вгадай число, Камінь-ножиці-папір, Статистика слів | Захищено | [practice_1](./practice_1) |
| 2 | Пиріг із родзинками | Захищено | [practice_2](./practice_2) |
| 3 | Судоку | Захищено | [practice_3](./practice_3) |
| 4 | Морський бій | Захищено | [practice_4](./practice_4/battleship) |
| 5 | Облік витрат | Захищено | [practice_5](./practice_5) |
| 6 | Аналіз даних про студентів | Захищено | [practice_6](./practice_6) |
| 7 | Шина подій, сервіс замовлень і перевірка даних користувача | Захищено | [practice_7](./practice_7) |

Позначення статусів:

- Не розпочато
- У процесі виконання
- Виконано
- Захищено
- Потребує доопрацювання

Таблицю оновлюю після зміни статусу роботи.

## Структура репозиторію

```text
tech-stack-ruby-tasks/
├── .gitignore
├── README.md
├── practice_1/
│   ├── README.md
│   ├── guess_number.rb
│   ├── Rock_paper_scissors.rb
│   └── word_stats.rb
├── practice_2/
│   ├── README.md
│   └── cut_cake.rb
├── practice_3/
│   ├── README.md
│   └── sudoku.rb
├── practice_4/
│   └── battleship/
│       ├── README.md
│       ├── main.rb
│       └── lib/
│           └── ...          (класи гри, див. README роботи)
├── practice_5/
│   ├── README.md
│   ├── expense_tracker.rb
│   └── expenses.json
├── practice_6/
│   ├── README.md
│   ├── student_analytics.rb
│   └── students.csv
├── practice_7/
│   ├── README.md
│   ├── event_bus.rb
│   ├── orders_service.rb
│   └── user_validation.rb
├── presentation/
│   ├── Factory_Method.pdf
│   └── factory_method.rb
└── test/
    ├── data/
    ├── output/
    └── report.rb
```

Директорії називаються послідовно: `practice_1`, `practice_2`, `practice_3` тощо.

## Як запустити програму

Для виконання робіт необхідно встановити Ruby. Сторонні бібліотеки не потрібні.

Перевірка версії Ruby:

```bash
ruby --version
```

Приклад запуску:

```bash
cd practice_5
ruby expense_tracker.rb
```

Якщо конкретна робота має інший спосіб запуску, це вказано в її директорії. Наприклад, «Морський бій» запускається з вкладеної папки:

```bash
cd practice_4/battleship
ruby main.rb
```

---

**Останнє оновлення:** 22.12.2026
