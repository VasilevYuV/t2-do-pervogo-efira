"""Survey lines shared by the shell, stairs, lift cars and route markers."""

STOREY = 21
SLAB = 0.85
LEVELS = ("Холл", "Служебный этаж", "Служебный этаж", "Планирование сети", "Радиосеть")
CARS = (
    ("A", -18, -47, 0),
    ("B", 0, -47, 0),
    ("C", 18, -47, 0),
    ("D", -18, -7, 180),
    ("E", 0, -7, 180),
    ("F", 18, -7, 180),
)


def level(number):
    return 0.12 + (number - 1) * STOREY
