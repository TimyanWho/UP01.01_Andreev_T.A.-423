# WSUniversalLib

Классическая библиотека классов для .NET Framework 4.8. Имя сборки: `WSUniversalLib.dll`.

## Публичный API

`WSUniversalLib.Calculation.GetQuantityForOrder(int categoryId, int supplierId, int count, float price, float discount)`

Метод возвращает целое количество условных единиц закупки, округляя результат вверх. При неверных входных данных возвращает `-1`.

`discount` передается долей от 0 до 1: 10% = `0.10f`, 25% = `0.25f`.

## Коэффициенты

- Категория 1: 1.15
- Категория 2: 1.40
- Категория 3: 2.05
- Поставщик 1: потери 0.3% (0.003)
- Поставщик 2: потери 0.12% (0.0012)

## Формула

`ceil(count * price * (1 - discount) * categoryCoefficient / (1 - supplierLoss))`

## Пример из задания

`new Calculation().GetQuantityForOrder(3, 1, 15, 200f, 0.10f)` возвращает `5552`.

## Сборка DLL

Откройте `WSUniversalLib.sln` в Visual Studio 2022 и выполните **Сборка → Собрать решение**. DLL будет создана в `WSUniversalLib/bin/Debug/WSUniversalLib.dll` (или `bin/Release`).

Проект не использует сторонние NuGet-пакеты.
