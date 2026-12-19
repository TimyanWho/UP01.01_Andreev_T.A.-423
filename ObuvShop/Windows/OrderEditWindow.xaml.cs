using System;
using System.Collections.ObjectModel;
using System.Globalization;
using System.Linq;
using System.Text;
using System.Windows;
using System.Windows.Controls;
using WSUniversalLib;

namespace ObuvShop.Windows
{
    public partial class OrderEditWindow : Window
    {
        private readonly Orders _editingOrder;
        private readonly ObservableCollection<OrderItemEditRow> _itemRows =
            new ObservableCollection<OrderItemEditRow>();

        public OrderEditWindow() : this(null)
        {
        }

        public OrderEditWindow(Orders order)
        {
            InitializeComponent();

            _editingOrder = order;
            WindowHeading.Text = order == null ? "Добавление заказа" : "Редактирование заказа №" + order.OrderID;
            Title = WindowHeading.Text;
            OrderIdPanel.Visibility = order == null ? Visibility.Collapsed : Visibility.Visible;
            DeleteOrderButton.Visibility = order == null ? Visibility.Collapsed : Visibility.Visible;

            OrderItemsDataGrid.ItemsSource = _itemRows;
            LoadLookupLists();
            LoadOrderData();
        }

        private void LoadLookupLists()
        {
            CustomerComboBox.ItemsSource = Core.Context.Users.OrderBy(x => x.FullName).ToList();
            CustomerComboBox.DisplayMemberPath = "FullName";
            CustomerComboBox.SelectedValuePath = "UserID";

            StatusComboBox.ItemsSource = Core.Context.OrderStatuses.OrderBy(x => x.Name).ToList();
            StatusComboBox.DisplayMemberPath = "Name";
            StatusComboBox.SelectedValuePath = "StatusID";

            PickupPointComboBox.ItemsSource = Core.Context.PickupPoints.OrderBy(x => x.PickupPointID).ToList();
            PickupPointComboBox.DisplayMemberPath = "Address";
            PickupPointComboBox.SelectedValuePath = "PickupPointID";
        }

        private void LoadOrderData()
        {
            if (_editingOrder == null)
            {
                OrderDatePicker.SelectedDate = DateTime.Today;
                PickupCodeTextBox.Text = ((Core.Context.Orders.Select(x => (int?)x.PickupCode).Max() ?? 900) + 1).ToString();

                OrderStatuses newStatus = Core.Context.OrderStatuses.FirstOrDefault(x => x.Name == "Новый");
                if (newStatus != null) StatusComboBox.SelectedValue = newStatus.StatusID;
                else if (StatusComboBox.Items.Count > 0) StatusComboBox.SelectedIndex = 0;

                if (CustomerComboBox.Items.Count > 0) CustomerComboBox.SelectedIndex = 0;
                if (PickupPointComboBox.Items.Count > 0) PickupPointComboBox.SelectedIndex = 0;
                _itemRows.Add(new OrderItemEditRow { Article = string.Empty, Quantity = 1 });
                return;
            }

            OrderIdTextBox.Text = _editingOrder.OrderID.ToString();
            CustomerComboBox.SelectedValue = _editingOrder.CustomerUserID;
            StatusComboBox.SelectedValue = _editingOrder.StatusID;
            PickupPointComboBox.SelectedValue = _editingOrder.PickupPointID;
            OrderDatePicker.SelectedDate = _editingOrder.OrderDate;
            DeliveryDatePicker.SelectedDate = _editingOrder.DeliveryDate;
            PickupCodeTextBox.Text = _editingOrder.PickupCode.ToString();

            var products = Core.Context.Products.ToList();
            var items = Core.Context.OrderItems
                .Where(x => x.OrderID == _editingOrder.OrderID)
                .ToList();

            foreach (OrderItems item in items)
            {
                Products product = products.FirstOrDefault(x => x.ProductID == item.ProductID);
                _itemRows.Add(new OrderItemEditRow
                {
                    Article = product == null ? string.Empty : product.Article,
                    Quantity = item.Quantity
                });
            }

            if (_itemRows.Count == 0)
            {
                _itemRows.Add(new OrderItemEditRow { Article = string.Empty, Quantity = 1 });
            }
        }

        private void AddItem_Click(object sender, RoutedEventArgs e)
        {
            ProcurementResultPanel.Visibility = Visibility.Collapsed;
            _itemRows.Add(new OrderItemEditRow { Article = string.Empty, Quantity = 1 });
            OrderItemsDataGrid.SelectedIndex = _itemRows.Count - 1;
            OrderItemsDataGrid.ScrollIntoView(OrderItemsDataGrid.SelectedItem);
        }

        private void RemoveItem_Click(object sender, RoutedEventArgs e)
        {
            OrderItemEditRow selected = OrderItemsDataGrid.SelectedItem as OrderItemEditRow;
            if (selected == null)
            {
                MessageBox.Show("Выберите позицию заказа, которую нужно удалить.",
                    "Позиция не выбрана", MessageBoxButton.OK, MessageBoxImage.Warning);
                return;
            }

            _itemRows.Remove(selected);
            ProcurementResultPanel.Visibility = Visibility.Collapsed;
        }

        private void CalculateProcurement_Click(object sender, RoutedEventArgs e)
        {
            OrderItemsDataGrid.CommitEdit(DataGridEditingUnit.Cell, true);
            OrderItemsDataGrid.CommitEdit(DataGridEditingUnit.Row, true);
            ProcurementResultPanel.Visibility = Visibility.Collapsed;

            if (_itemRows.Count == 0)
            {
                ShowValidationError("Добавьте хотя бы одну позицию заказа.");
                return;
            }

            try
            {
                var products = Core.Context.Products.ToList();
                var calculator = new Calculation();
                var details = new StringBuilder();
                long total = 0;

                foreach (OrderItemEditRow row in _itemRows)
                {
                    if (string.IsNullOrWhiteSpace(row.Article) || row.Quantity <= 0)
                    {
                        ShowValidationError("Для расчёта у каждой позиции укажите существующий артикул и положительное количество.");
                        return;
                    }

                    Products product = products.FirstOrDefault(x =>
                        string.Equals(x.Article, row.Article.Trim(), StringComparison.CurrentCultureIgnoreCase));

                    if (product == null)
                    {
                        ShowValidationError("Артикул «" + row.Article.Trim() + "» отсутствует в каталоге товаров.");
                        return;
                    }

                    // БД хранит скидку в процентах (например, 10), библиотека принимает долю (0.10).
                    float discount = Convert.ToSingle(product.DiscountPercent / 100m);

                    int calculatedQuantity = calculator.GetQuantityForOrder(
                        product.CategoryID,
                        product.SupplierID,
                        row.Quantity,
                        Convert.ToSingle(product.Price),
                        discount);

                    if (calculatedQuantity < 0)
                    {
                        ShowValidationError(
                            "Библиотека вернула -1 для товара «" + product.Article + "».\n" +
                            "Проверьте значения: категория " + product.CategoryID +
                            ", поставщик " + product.SupplierID +
                            ", количество " + row.Quantity +
                            ", цена " + product.Price +
                            ", скидка " + product.DiscountPercent + "%.");
                        return;
                    }

                    total += calculatedQuantity;
                    details.AppendLine(product.Article + " × " + row.Quantity + " → " + calculatedQuantity + " усл. ед.");
                }

                string result = details.ToString() + Environment.NewLine +
                    "Итого: " + total + " условных единиц закупки.";

                ProcurementResultText.Text = result;
                ProcurementResultPanel.Visibility = Visibility.Visible;
                OrderEditScrollViewer.ScrollToEnd();

                // Диалог сразу показывает, что библиотека выполнила расчёт.
                MessageBox.Show(
                    "Библиотека WSUniversalLib успешно рассчитала закупочный объём.\n\n" + result +
                    "\n\nРасчёт не изменяет заказ и складские остатки.",
                    "Результат расчёта закупочного объёма",
                    MessageBoxButton.OK,
                    MessageBoxImage.Information);
            }
            catch (Exception ex)
            {
                MessageBox.Show(
                    "Не удалось выполнить расчёт через WSUniversalLib.\n\n" + ex.Message,
                    "Ошибка расчёта", MessageBoxButton.OK, MessageBoxImage.Error);
            }
        }

        private void Save_Click(object sender, RoutedEventArgs e)
        {
            OrderItemsDataGrid.CommitEdit(DataGridEditingUnit.Cell, true);
            OrderItemsDataGrid.CommitEdit(DataGridEditingUnit.Row, true);

            if (!(CustomerComboBox.SelectedValue is int) ||
                !(StatusComboBox.SelectedValue is int) ||
                !(PickupPointComboBox.SelectedValue is int))
            {
                ShowValidationError("Выберите клиента, статус заказа и пункт выдачи.");
                return;
            }

            if (_itemRows.Count == 0 || _itemRows.Any(x =>
                    string.IsNullOrWhiteSpace(x.Article) || x.Quantity <= 0))
            {
                ShowValidationError("Добавьте хотя бы одну позицию заказа. У каждой позиции должен быть артикул и положительное количество.");
                return;
            }

            int pickupCode;
            if (!int.TryParse(PickupCodeTextBox.Text, NumberStyles.Integer,
                    CultureInfo.CurrentCulture, out pickupCode) || pickupCode <= 0)
            {
                ShowValidationError("Не удалось определить код получения заказа.");
                return;
            }

            DateTime? orderDate = OrderDatePicker.SelectedDate?.Date;
            DateTime? deliveryDate = DeliveryDatePicker.SelectedDate?.Date;

            if (_editingOrder == null && !orderDate.HasValue)
            {
                ShowValidationError("Укажите дату заказа.");
                return;
            }

            if (orderDate.HasValue && deliveryDate.HasValue && deliveryDate.Value < orderDate.Value)
            {
                ShowValidationError("Дата выдачи не может быть раньше даты заказа.");
                return;
            }

            try
            {
                var products = Core.Context.Products.ToList();
                var resolvedItems = _itemRows.Select(row =>
                {
                    Products product = products.FirstOrDefault(x =>
                        string.Equals(x.Article, row.Article.Trim(), StringComparison.CurrentCultureIgnoreCase));
                    return new { Product = product, row.Quantity, Article = row.Article.Trim() };
                }).ToList();

                var missingArticle = resolvedItems.FirstOrDefault(x => x.Product == null);
                if (missingArticle != null)
                {
                    ShowValidationError("Артикул «" + missingArticle.Article + "» отсутствует в каталоге товаров.");
                    return;
                }

                using (var transaction = Core.Context.Database.BeginTransaction())
                {
                    Orders order = _editingOrder ?? new Orders();
                    order.OrderDate = orderDate;
                    order.DeliveryDate = deliveryDate;
                    order.PickupPointID = (int)PickupPointComboBox.SelectedValue;
                    order.CustomerUserID = (int)CustomerComboBox.SelectedValue;
                    order.PickupCode = pickupCode;
                    order.StatusID = (int)StatusComboBox.SelectedValue;

                    if (_editingOrder == null)
                    {
                        Core.Context.Orders.Add(order);
                    }

                    Core.Context.SaveChanges();

                    if (_editingOrder != null)
                    {
                        Core.Context.OrderItems.RemoveRange(
                            Core.Context.OrderItems.Where(x => x.OrderID == order.OrderID));
                    }

                    foreach (var item in resolvedItems)
                    {
                        Core.Context.OrderItems.Add(new OrderItems
                        {
                            OrderID = order.OrderID,
                            ProductID = item.Product.ProductID,
                            Quantity = item.Quantity
                        });
                    }

                    Core.Context.SaveChanges();
                    transaction.Commit();
                }

                DialogResult = true;
                Close();
            }
            catch (Exception ex)
            {
                MessageBox.Show("Не удалось сохранить заказ.\n\nПроверьте выбранные значения и подключение к базе данных.\n\nПодробности: " + ex.Message,
                    "Ошибка сохранения", MessageBoxButton.OK, MessageBoxImage.Error);
            }
        }

        private void DeleteOrder_Click(object sender, RoutedEventArgs e)
        {
            if (_editingOrder == null) return;

            MessageBoxResult answer = MessageBox.Show(
                "Удалить заказ №" + _editingOrder.OrderID + "? Все его позиции также будут удалены.",
                "Подтверждение удаления",
                MessageBoxButton.YesNo,
                MessageBoxImage.Warning);

            if (answer != MessageBoxResult.Yes) return;

            try
            {
                using (var transaction = Core.Context.Database.BeginTransaction())
                {
                    var orderItems = Core.Context.OrderItems
                        .Where(x => x.OrderID == _editingOrder.OrderID)
                        .ToList();

                    Core.Context.OrderItems.RemoveRange(orderItems);
                    Core.Context.Orders.Remove(_editingOrder);
                    Core.Context.SaveChanges();
                    transaction.Commit();
                }

                MessageBox.Show("Заказ №" + _editingOrder.OrderID + " удалён.",
                    "Заказ удалён", MessageBoxButton.OK, MessageBoxImage.Information);

                DialogResult = true;
                Close();
            }
            catch (Exception ex)
            {
                MessageBox.Show("Не удалось удалить заказ.\n\n" + ex.Message,
                    "Ошибка удаления", MessageBoxButton.OK, MessageBoxImage.Error);
            }
        }

        private void ShowValidationError(string message)
        {
            MessageBox.Show(message, "Проверьте данные", MessageBoxButton.OK, MessageBoxImage.Warning);
        }

        private void Cancel_Click(object sender, RoutedEventArgs e)
        {
            DialogResult = false;
            Close();
        }

        public class OrderItemEditRow
        {
            public string Article { get; set; }
            public int Quantity { get; set; }
        }
    }
}
