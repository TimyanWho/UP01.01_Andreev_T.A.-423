using System;
using System.Collections.Generic;
using System.IO;
using System.Diagnostics;
using System.Globalization;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;

namespace ObuvShop.Windows
{
    public partial class MainWindow : Window
    {
        private readonly Users _currentUser;
        private readonly string _roleName;
        private readonly bool _isAdmin;
        private readonly bool _canUseProductFilters;
        private bool _initializing;
        private List<ProductCard> _allProducts = new List<ProductCard>();

        public MainWindow(Users currentUser, string roleName)
        {
            InitializeComponent();

            _currentUser = currentUser;
            _roleName = string.IsNullOrWhiteSpace(roleName) ? "Гость" : roleName;
            _isAdmin = _roleName == "Администратор";
            _canUseProductFilters = _isAdmin || _roleName == "Менеджер";

            UserNameText.Text = _currentUser == null ? "Гость" : _currentUser.FullName;
            UserRoleText.Text = _roleName;

            ManagerToolsPanel.Visibility = _canUseProductFilters ? Visibility.Visible : Visibility.Collapsed;
            AddProductButton.Visibility = _isAdmin ? Visibility.Visible : Visibility.Collapsed;
            OrdersButton.Visibility = (_isAdmin || _roleName == "Менеджер")
                ? Visibility.Visible
                : Visibility.Collapsed;
            ActivityMonitorButton.Visibility = _isAdmin ? Visibility.Visible : Visibility.Collapsed;

            _initializing = true;
            SupplierComboBox.Items.Clear();
            SupplierComboBox.Items.Add("Все поставщики");
            SupplierComboBox.SelectedIndex = 0;
            SortComboBox.SelectedIndex = 0;
            _initializing = false;

            LoadProducts();
        }

        private void LoadProducts()
        {
            try
            {
                List<Products> products = Core.Context.Products.ToList();
                List<Categories> categories = Core.Context.Categories.ToList();
                List<Manufacturers> manufacturers = Core.Context.Manufacturers.ToList();
                List<Suppliers> suppliers = Core.Context.Suppliers.ToList();
                List<Units> units = Core.Context.Units.ToList();
                List<ProductSizes> allSizes = Core.Context.ProductSizes.ToList();

                _allProducts = products.Select(product =>
                {
                    List<ProductSizes> sizes = allSizes
                        .Where(size => size.ProductID == product.ProductID)
                        .OrderBy(size => size.ShoeSize)
                        .ToList();

                    string imageRelativePath = (product.ImagePath ?? string.Empty)
                        .Replace('/', Path.DirectorySeparatorChar);
                    string imageFullPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, imageRelativePath);

                    if (string.IsNullOrWhiteSpace(product.ImagePath) || !File.Exists(imageFullPath))
                    {
                        imageFullPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Resources", "picture.png");
                    }

                    return new ProductCard
                    {
                        Product = product,
                        CategoryName = categories.FirstOrDefault(x => x.CategoryID == product.CategoryID)?.Name ?? string.Empty,
                        ManufacturerName = manufacturers.FirstOrDefault(x => x.ManufacturerID == product.ManufacturerID)?.Name ?? string.Empty,
                        SupplierName = suppliers.FirstOrDefault(x => x.SupplierID == product.SupplierID)?.Name ?? string.Empty,
                        UnitName = units.FirstOrDefault(x => x.UnitID == product.UnitID)?.Name ?? string.Empty,
                        TotalStock = sizes.Sum(x => x.Quantity),
                        SizesText = sizes.Count == 0
                            ? "Размеры: не указаны"
                            : "Размеры и остатки: " + string.Join(", ", sizes.Select(x => x.ShoeSize + " (" + x.Quantity + ")")),
                        ImageSource = imageFullPath,
                        CardCursor = _isAdmin ? Cursors.Hand : Cursors.Arrow,
                        CardToolTip = _isAdmin ? "Нажмите на карточку, чтобы открыть редактирование товара." : null
                    };
                }).ToList();

                if (_canUseProductFilters)
                {
                    _initializing = true;
                    string selectedSupplier = SupplierComboBox.SelectedItem as string;
                    SupplierComboBox.Items.Clear();
                    SupplierComboBox.Items.Add("Все поставщики");
                    foreach (string supplierName in _allProducts
                        .Select(x => x.SupplierName)
                        .Distinct()
                        .OrderBy(x => x))
                    {
                        SupplierComboBox.Items.Add(supplierName);
                    }

                    SupplierComboBox.SelectedItem = string.IsNullOrWhiteSpace(selectedSupplier)
                        ? "Все поставщики"
                        : selectedSupplier;
                    if (SupplierComboBox.SelectedIndex < 0)
                    {
                        SupplierComboBox.SelectedIndex = 0;
                    }
                    _initializing = false;
                }

                ApplyFilters();
            }
            catch (Exception ex)
            {
                MessageBox.Show(
                    "Не удалось загрузить список товаров из базы данных.\n\nПроверьте подключение и выполнение SQL-скрипта.\n\nПодробности: " + ex.Message,
                    "Ошибка загрузки товаров", MessageBoxButton.OK, MessageBoxImage.Error);
            }
        }

        private void ApplyFilters()
        {
            IEnumerable<ProductCard> result = _allProducts;

            if (_canUseProductFilters)
            {
                string searchText = SearchTextBox.Text.Trim();
                if (!string.IsNullOrWhiteSpace(searchText))
                {
                    result = result.Where(card =>
                        Contains(card.Product.Article, searchText) ||
                        Contains(card.Product.ProductName, searchText) ||
                        Contains(card.Product.Description, searchText) ||
                        Contains(card.CategoryName, searchText) ||
                        Contains(card.ManufacturerName, searchText) ||
                        Contains(card.SupplierName, searchText) ||
                        Contains(card.UnitName, searchText) ||
                        Contains(card.SizesText, searchText) ||
                        Contains(card.Product.ImagePath, searchText));
                }

                string supplier = SupplierComboBox.SelectedItem as string;
                if (!string.IsNullOrWhiteSpace(supplier) && supplier != "Все поставщики")
                {
                    result = result.Where(card => card.SupplierName == supplier);
                }

                int sortIndex = SortComboBox.SelectedIndex;
                if (sortIndex == 1)
                {
                    result = result.OrderBy(card => card.TotalStock);
                }
                else if (sortIndex == 2)
                {
                    result = result.OrderByDescending(card => card.TotalStock);
                }
            }

            List<ProductCard> visibleProducts = result.ToList();
            ProductsItemsControl.ItemsSource = visibleProducts;
            NoProductsText.Visibility = visibleProducts.Count == 0
                ? Visibility.Visible
                : Visibility.Collapsed;
        }

        private static bool Contains(string source, string searchText)
        {
            return !string.IsNullOrEmpty(source) &&
                   source.IndexOf(searchText, StringComparison.CurrentCultureIgnoreCase) >= 0;
        }

        private void SearchTextBox_TextChanged(object sender, TextChangedEventArgs e)
        {
            if (!_initializing) ApplyFilters();
        }

        private void SupplierComboBox_SelectionChanged(object sender, SelectionChangedEventArgs e)
        {
            if (!_initializing) ApplyFilters();
        }

        private void SortComboBox_SelectionChanged(object sender, SelectionChangedEventArgs e)
        {
            if (!_initializing) ApplyFilters();
        }

        private void AddProduct_Click(object sender, RoutedEventArgs e)
        {
            if (!_isAdmin) return;

            OpenProductEditor(null);
        }

        // Для администратора нажатие на любую часть карточки открывает редактирование.
        // Для остальных ролей карточки остаются только для просмотра.
        private void ProductCard_MouseLeftButtonUp(object sender, MouseButtonEventArgs e)
        {
            if (!_isAdmin) return;

            ProductCard card = (sender as FrameworkElement)?.DataContext as ProductCard;
            if (card == null || card.Product == null) return;

            e.Handled = true;
            OpenProductEditor(card.Product);
        }

        private void OpenProductEditor(Products product)
        {
            if (!_isAdmin) return;

            ProductEditWindow editWindow = product == null
                ? new ProductEditWindow()
                : new ProductEditWindow(product);
            editWindow.Owner = this;

            if (editWindow.ShowDialog() == true)
            {
                ReloadContext();
                LoadProducts();
            }
        }

        private void Orders_Click(object sender, RoutedEventArgs e)
        {
            if (!_isAdmin && _roleName != "Менеджер") return;

            OrdersWindow ordersWindow = new OrdersWindow(_isAdmin);
            ordersWindow.Owner = this;
            ordersWindow.ShowDialog();

            ReloadContext();
        }

        // Запуск отдельной C++-программы мониторинга процесса ObuvShop.exe.
        private void ActivityMonitor_Click(object sender, RoutedEventArgs e)
        {
            string monitorPath = Path.Combine(
                AppDomain.CurrentDomain.BaseDirectory,
                "ObuvShopActivityMonitor.exe");

            if (!File.Exists(monitorPath))
            {
                MessageBox.Show(
                    "Файл мониторинга не найден.\n\nСначала пересоберите основное решение ObuvShop.sln. Проект ObuvShopActivityMonitor должен собираться в конфигурации Debug | x64.\n\nОжидаемый путь: " + monitorPath,
                    "Мониторинг активности",
                    MessageBoxButton.OK,
                    MessageBoxImage.Information);
                return;
            }

            try
            {
                Process.Start(new ProcessStartInfo
                {
                    FileName = monitorPath,
                    WorkingDirectory = AppDomain.CurrentDomain.BaseDirectory,
                    UseShellExecute = true
                });
            }
            catch (Exception ex)
            {
                MessageBox.Show(
                    "Не удалось запустить мониторинг активности.\n\n" + ex.Message,
                    "Ошибка запуска монитора",
                    MessageBoxButton.OK,
                    MessageBoxImage.Error);
            }
        }

        private void Logout_Click(object sender, RoutedEventArgs e)
        {
            LoginWindow loginWindow = new LoginWindow();
            loginWindow.Show();
            Close();
        }

        private static void ReloadContext()
        {
            Core.Context.Dispose();
            Core.Context = new ObuvShop_UPEntities();
        }

        // Вспомогательный класс только для отображения карточки товара в WPF.
        // Не является сущностью базы данных и не входит в EDMX.
        public class ProductCard
        {
            public Products Product { get; set; }
            public string CategoryName { get; set; }
            public string ManufacturerName { get; set; }
            public string SupplierName { get; set; }
            public string UnitName { get; set; }
            public int TotalStock { get; set; }
            public string SizesText { get; set; }
            public string ImageSource { get; set; }
            public Cursor CardCursor { get; set; }
            public string CardToolTip { get; set; }

            public string Title
            {
                get { return CategoryName + " | " + Product.ProductName; }
            }

            public string StockText
            {
                get { return "Количество на складе: " + TotalStock; }
            }

            public string DiscountText
            {
                get
                {
                    return Product.DiscountPercent > 0
                        ? "Скидка " + Product.DiscountPercent.ToString("0.##", CultureInfo.CurrentCulture) + "%"
                        : "Без скидки";
                }
            }

            public string OldPriceText
            {
                get
                {
                    return Product.DiscountPercent > 0
                        ? Product.Price.ToString("N2", CultureInfo.CurrentCulture) + " ₽"
                        : string.Empty;
                }
            }

            public string FinalPriceText
            {
                get
                {
                    decimal result = Product.Price * (100m - Product.DiscountPercent) / 100m;
                    return result.ToString("N2", CultureInfo.CurrentCulture) + " ₽";
                }
            }

            public string CardBackground
            {
                get
                {
                    if (TotalStock == 0) return "#ADD8E6";
                    if (Product.DiscountPercent > 15m) return "#2E8B57";
                    return "#FFFFFF";
                }
            }
        }

    }
}
