using System;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;

namespace ObuvShop.Windows
{
    public partial class OrdersWindow : Window
    {
        private readonly bool _isAdmin;

        public OrdersWindow(bool isAdmin)
        {
            InitializeComponent();
            _isAdmin = isAdmin;

            AddOrderButton.Visibility = _isAdmin ? Visibility.Visible : Visibility.Collapsed;
            AdminHintText.Visibility = _isAdmin ? Visibility.Visible : Visibility.Collapsed;

            LoadOrders();
        }

        private void LoadOrders()
        {
            try
            {
                var orders = Core.Context.Orders.OrderByDescending(x => x.OrderID).ToList();
                var statuses = Core.Context.OrderStatuses.ToList();
                var points = Core.Context.PickupPoints.ToList();
                var users = Core.Context.Users.ToList();
                var products = Core.Context.Products.ToList();
                var items = Core.Context.OrderItems.ToList();

                var cards = orders.Select(order => new OrderCard
                {
                    Order = order,
                    StatusName = statuses.FirstOrDefault(x => x.StatusID == order.StatusID)?.Name ?? string.Empty,
                    PickupAddress = points.FirstOrDefault(x => x.PickupPointID == order.PickupPointID)?.Address ?? string.Empty,
                    CustomerName = users.FirstOrDefault(x => x.UserID == order.CustomerUserID)?.FullName ?? string.Empty,
                    OrderDateText = order.OrderDate.HasValue ? order.OrderDate.Value.ToString("dd.MM.yyyy") : "Не указана",
                    DeliveryDateText = order.DeliveryDate.HasValue ? order.DeliveryDate.Value.ToString("dd.MM.yyyy") : "Не указана",
                    ArticlesText = string.Join(", ", items
                        .Where(item => item.OrderID == order.OrderID)
                        .Select(item =>
                        {
                            Products product = products.FirstOrDefault(x => x.ProductID == item.ProductID);
                            return product == null ? string.Empty : product.Article + " × " + item.Quantity;
                        })
                        .Where(text => !string.IsNullOrWhiteSpace(text))),
                    AdminVisibility = _isAdmin ? Visibility.Visible : Visibility.Collapsed,
                    CardCursor = _isAdmin ? Cursors.Hand : Cursors.Arrow,
                    CardToolTip = _isAdmin ? "Нажмите, чтобы открыть заказ" : string.Empty
                }).ToList();

                OrdersItemsControl.ItemsSource = cards;
            }
            catch (Exception ex)
            {
                MessageBox.Show("Не удалось загрузить заказы из базы данных.\n\n" + ex.Message,
                    "Ошибка загрузки заказов", MessageBoxButton.OK, MessageBoxImage.Error);
            }
        }

        private void AddOrder_Click(object sender, RoutedEventArgs e)
        {
            if (!_isAdmin) return;

            OrderEditWindow editWindow = new OrderEditWindow();
            editWindow.Owner = this;
            if (editWindow.ShowDialog() == true)
            {
                LoadOrders();
            }
        }

        private void OrderCard_MouseLeftButtonUp(object sender, MouseButtonEventArgs e)
        {
            if (!_isAdmin) return;

            Border cardBorder = sender as Border;
            Orders order = cardBorder == null ? null : cardBorder.Tag as Orders;
            if (order == null) return;

            e.Handled = true;

            OrderEditWindow editWindow = new OrderEditWindow(order);
            editWindow.Owner = this;
            if (editWindow.ShowDialog() == true)
            {
                LoadOrders();
            }
        }

        private void Back_Click(object sender, RoutedEventArgs e)
        {
            Close();
        }

        public class OrderCard
        {
            public Orders Order { get; set; }
            public string OrderIDText { get { return Order == null ? string.Empty : "Заказ №" + Order.OrderID; } }
            public string ArticlesText { get; set; }
            public string StatusName { get; set; }
            public string PickupAddress { get; set; }
            public string CustomerName { get; set; }
            public string OrderDateText { get; set; }
            public string DeliveryDateText { get; set; }
            public Visibility AdminVisibility { get; set; }
            public Cursor CardCursor { get; set; }
            public string CardToolTip { get; set; }
        }
    }
}
