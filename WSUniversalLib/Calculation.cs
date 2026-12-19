using System;

namespace WSUniversalLib
{
    /// <summary>
    /// Расчет закупочного объема товара с учетом категории,
    /// скидки и страхового запаса поставщика.
    /// </summary>
    public class Calculation
    {
        /// <summary>
        /// Рассчитывает количество условных единиц закупки.
        /// discount передается долей от 0 до 1: например, 10% = 0.10f.
        /// Возвращает -1, если входные данные некорректны.
        /// </summary>
        public int GetQuantityForOrder(
            int categoryId,
            int supplierId,
            int count,
            float price,
            float discount)
        {
            if (count <= 0 ||
                float.IsNaN(price) || float.IsInfinity(price) || price <= 0f ||
                float.IsNaN(discount) || float.IsInfinity(discount) ||
                discount < 0f || discount > 1f)
            {
                return -1;
            }

            double categoryCoefficient;
            switch (categoryId)
            {
                case 1:
                    categoryCoefficient = 1.15d;
                    break;
                case 2:
                    categoryCoefficient = 1.4d;
                    break;
                case 3:
                    categoryCoefficient = 2.05d;
                    break;
                default:
                    return -1;
            }

            double supplierLoss;
            switch (supplierId)
            {
                case 1:
                    supplierLoss = 0.003d;  // 0.3%
                    break;
                case 2:
                    supplierLoss = 0.0012d; // 0.12%
                    break;
                default:
                    return -1;
            }

            double discountedPrice = (double)price * (1d - discount);
            double baseQuantity = count * discountedPrice * categoryCoefficient;
            double quantityWithReserve = baseQuantity / (1d - supplierLoss);

            if (double.IsNaN(quantityWithReserve) ||
                double.IsInfinity(quantityWithReserve) ||
                quantityWithReserve < 0d ||
                quantityWithReserve > int.MaxValue)
            {
                return -1;
            }

            return (int)Math.Ceiling(quantityWithReserve);
        }
    }
}
