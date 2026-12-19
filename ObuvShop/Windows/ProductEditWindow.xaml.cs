using Microsoft.Win32;
using System;
using System.Collections.ObjectModel;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media.Imaging;
using System.Windows.Media;

namespace ObuvShop.Windows
{
    public partial class ProductEditWindow : Window
    {
        private readonly Products _editingProduct;
        private readonly ObservableCollection<StockRow> _stockRows = new ObservableCollection<StockRow>();
        private string _selectedImageFile;
        private string _oldImagePath;

        public ProductEditWindow()
            : this(null)
        {
        }

        public ProductEditWindow(Products product)
        {
            InitializeComponent();

            _editingProduct = product;
            WindowHeading.Text = product == null ? "Добавление товара" : "Редактирование товара";
            Title = WindowHeading.Text;
            ProductIdPanel.Visibility = product == null ? Visibility.Collapsed : Visibility.Visible;
            DeleteProductButton.Visibility = product == null ? Visibility.Collapsed : Visibility.Visible;

            SizesDataGrid.ItemsSource = _stockRows;
            _stockRows.CollectionChanged += (sender, args) => UpdateTotalStock();

            LoadLookupLists();
            LoadProductData();
        }

        private void LoadLookupLists()
        {
            CategoryComboBox.ItemsSource = Core.Context.Categories.OrderBy(x => x.Name).ToList();
            CategoryComboBox.DisplayMemberPath = "Name";
            CategoryComboBox.SelectedValuePath = "CategoryID";

            ManufacturerComboBox.ItemsSource = Core.Context.Manufacturers.OrderBy(x => x.Name).ToList();
            ManufacturerComboBox.DisplayMemberPath = "Name";
            ManufacturerComboBox.SelectedValuePath = "ManufacturerID";

            SupplierComboBox.ItemsSource = Core.Context.Suppliers.OrderBy(x => x.Name).ToList();
            SupplierComboBox.DisplayMemberPath = "Name";
            SupplierComboBox.SelectedValuePath = "SupplierID";

            UnitComboBox.ItemsSource = Core.Context.Units.OrderBy(x => x.Name).ToList();
            UnitComboBox.DisplayMemberPath = "Name";
            UnitComboBox.SelectedValuePath = "UnitID";
        }

        private void LoadProductData()
        {
            if (_editingProduct == null)
            {
                DiscountTextBox.Text = "0";
                PriceTextBox.Text = "0";
                _stockRows.Add(new StockRow { ShoeSize = 36, Quantity = 0 });
                ShowPlaceholder();
                return;
            }

            ProductIdTextBox.Text = _editingProduct.ProductID.ToString();
            ArticleTextBox.Text = _editingProduct.Article;
            ProductNameTextBox.Text = _editingProduct.ProductName;
            CategoryComboBox.SelectedValue = _editingProduct.CategoryID;
            ManufacturerComboBox.SelectedValue = _editingProduct.ManufacturerID;
            SupplierComboBox.SelectedValue = _editingProduct.SupplierID;
            PriceTextBox.Text = _editingProduct.Price.ToString(CultureInfo.CurrentCulture);
            UnitComboBox.SelectedValue = _editingProduct.UnitID;
            DiscountTextBox.Text = _editingProduct.DiscountPercent.ToString(CultureInfo.CurrentCulture);
            DescriptionTextBox.Text = _editingProduct.Description;
            _oldImagePath = _editingProduct.ImagePath;

            foreach (ProductSizes size in Core.Context.ProductSizes
                .Where(x => x.ProductID == _editingProduct.ProductID)
                .OrderBy(x => x.ShoeSize)
                .ToList())
            {
                _stockRows.Add(new StockRow { ShoeSize = size.ShoeSize, Quantity = size.Quantity });
            }

            LoadCurrentImage();
            UpdateTotalStock();
        }

        private void LoadCurrentImage()
        {
            string relative = (_oldImagePath ?? string.Empty).Replace('/', Path.DirectorySeparatorChar);
            string fullPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, relative);

            if (!string.IsNullOrWhiteSpace(_oldImagePath) && File.Exists(fullPath))
            {
                ImagePreview.Source = LoadBitmap(fullPath);
            }
            else
            {
                ShowPlaceholder();
            }
        }

        private void ShowPlaceholder()
        {
            string path = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Resources", "picture.png");
            if (File.Exists(path)) ImagePreview.Source = LoadBitmap(path);
        }

        private static BitmapImage LoadBitmap(string path)
        {
            BitmapImage bitmap = new BitmapImage();
            bitmap.BeginInit();
            bitmap.CacheOption = BitmapCacheOption.OnLoad;
            bitmap.UriSource = new Uri(path, UriKind.Absolute);
            bitmap.EndInit();
            bitmap.Freeze();
            return bitmap;
        }

        private void BrowseImage_Click(object sender, RoutedEventArgs e)
        {
            OpenFileDialog dialog = new OpenFileDialog
            {
                Title = "Выберите фотографию товара",
                Filter = "Изображения (*.png;*.jpg;*.jpeg;*.bmp)|*.png;*.jpg;*.jpeg;*.bmp",
                Multiselect = false
            };

            if (dialog.ShowDialog() == true)
            {
                _selectedImageFile = dialog.FileName;
                ImagePreview.Source = LoadBitmap(_selectedImageFile);
            }
        }

        private void AddSize_Click(object sender, RoutedEventArgs e)
        {
            int nextSize = 36;
            if (_stockRows.Count > 0) nextSize = _stockRows.Max(x => x.ShoeSize) + 1;
            _stockRows.Add(new StockRow { ShoeSize = nextSize, Quantity = 0 });
            UpdateTotalStock();
        }

        private void RemoveSize_Click(object sender, RoutedEventArgs e)
        {
            StockRow selected = SizesDataGrid.SelectedItem as StockRow;
            if (selected == null)
            {
                MessageBox.Show("Выберите размер, который нужно удалить.",
                    "Размер не выбран", MessageBoxButton.OK, MessageBoxImage.Warning);
                return;
            }

            _stockRows.Remove(selected);
            UpdateTotalStock();
        }

        private void SizesDataGrid_CellEditEnding(object sender, DataGridCellEditEndingEventArgs e)
        {
            Dispatcher.BeginInvoke(new Action(UpdateTotalStock));
        }

        private void UpdateTotalStock()
        {
            TotalStockText.Text = "Общее количество на складе: " + _stockRows.Sum(x => x.Quantity);
        }

        private void DeleteProduct_Click(object sender, RoutedEventArgs e)
        {
            if (_editingProduct == null) return;

            try
            {
                bool usedInOrder = Core.Context.OrderItems
                    .Any(item => item.ProductID == _editingProduct.ProductID);

                if (usedInOrder)
                {
                    MessageBox.Show(
                        "Этот товар присутствует в заказе, поэтому его нельзя удалить.",
                        "Удаление невозможно", MessageBoxButton.OK, MessageBoxImage.Warning);
                    return;
                }

                MessageBoxResult answer = MessageBox.Show(
                    "Удалить товар «" + _editingProduct.ProductName + "» (артикул " +
                    _editingProduct.Article + ")?\n\nВсе остатки по размерам также будут удалены.",
                    "Подтверждение удаления", MessageBoxButton.YesNo, MessageBoxImage.Warning);

                if (answer != MessageBoxResult.Yes) return;

                Core.Context.ProductSizes.RemoveRange(
                    Core.Context.ProductSizes.Where(size => size.ProductID == _editingProduct.ProductID));
                Core.Context.Products.Remove(_editingProduct);
                Core.Context.SaveChanges();

                MessageBox.Show("Товар удален.", "Готово",
                    MessageBoxButton.OK, MessageBoxImage.Information);

                // true сообщает главному окну, что каталог нужно обновить.
                DialogResult = true;
                Close();
            }
            catch (Exception ex)
            {
                MessageBox.Show("Не удалось удалить товар.\n\n" + ex.Message,
                    "Ошибка удаления", MessageBoxButton.OK, MessageBoxImage.Error);
            }
        }

        private void Save_Click(object sender, RoutedEventArgs e)
        {
            string newImagePath = null;
            bool saved = false;
            SizesDataGrid.CommitEdit(DataGridEditingUnit.Cell, true);
            SizesDataGrid.CommitEdit(DataGridEditingUnit.Row, true);

            string article = ArticleTextBox.Text.Trim();
            string productName = ProductNameTextBox.Text.Trim();
            string description = DescriptionTextBox.Text.Trim();

            if (string.IsNullOrWhiteSpace(article) || string.IsNullOrWhiteSpace(productName) ||
                string.IsNullOrWhiteSpace(description))
            {
                ShowValidationError("Заполните артикул, наименование и описание.");
                return;
            }

            if (!(CategoryComboBox.SelectedValue is int) ||
                !(ManufacturerComboBox.SelectedValue is int) ||
                !(SupplierComboBox.SelectedValue is int) ||
                !(UnitComboBox.SelectedValue is int))
            {
                ShowValidationError("Выберите категорию, производителя, поставщика и единицу измерения.");
                return;
            }

            decimal price;
            decimal discount;
            if (!decimal.TryParse(PriceTextBox.Text.Trim(), NumberStyles.Number,
                    CultureInfo.CurrentCulture, out price) || price < 0)
            {
                ShowValidationError("Цена должна быть числом и не может быть отрицательной.");
                return;
            }

            if (!decimal.TryParse(DiscountTextBox.Text.Trim(), NumberStyles.Number,
                    CultureInfo.CurrentCulture, out discount) || discount < 0 || discount > 100)
            {
                ShowValidationError("Скидка должна быть числом от 0 до 100.");
                return;
            }

            if (_stockRows.Count == 0 ||
                _stockRows.Any(x => x.ShoeSize <= 0 || x.Quantity < 0) ||
                _stockRows.GroupBy(x => x.ShoeSize).Any(group => group.Count() > 1))
            {
                ShowValidationError("Укажите хотя бы один размер. Размеры должны быть уникальными, а количество не может быть отрицательным.");
                return;
            }

            try
            {
                bool duplicateArticle = Core.Context.Products.Any(x =>
                    x.Article == article && (_editingProduct == null || x.ProductID != _editingProduct.ProductID));

                if (duplicateArticle)
                {
                    ShowValidationError("Товар с таким артикулом уже существует. Укажите другой артикул.");
                    return;
                }

                if (!string.IsNullOrWhiteSpace(_selectedImageFile))
                {
                    newImagePath = SaveResizedImage(_selectedImageFile);
                }

                Products product = _editingProduct ?? new Products();

                using (var transaction = Core.Context.Database.BeginTransaction())
                {
                    product.Article = article;
                    product.ProductName = productName;
                    product.CategoryID = (int)CategoryComboBox.SelectedValue;
                    product.Description = description;
                    product.ManufacturerID = (int)ManufacturerComboBox.SelectedValue;
                    product.SupplierID = (int)SupplierComboBox.SelectedValue;
                    product.Price = price;
                    product.UnitID = (int)UnitComboBox.SelectedValue;
                    product.DiscountPercent = discount;

                    if (newImagePath != null) product.ImagePath = newImagePath;

                    if (_editingProduct == null)
                    {
                        Core.Context.Products.Add(product);
                    }

                    Core.Context.SaveChanges();

                    Core.Context.ProductSizes.RemoveRange(
                        Core.Context.ProductSizes.Where(x => x.ProductID == product.ProductID));

                    foreach (StockRow row in _stockRows)
                    {
                        Core.Context.ProductSizes.Add(new ProductSizes
                        {
                            ProductID = product.ProductID,
                            ShoeSize = row.ShoeSize,
                            Quantity = row.Quantity
                        });
                    }

                    Core.Context.SaveChanges();
                    transaction.Commit();
                    saved = true;
                }

                if (newImagePath != null && IsApplicationPhoto(_oldImagePath))
                {
                    try
                    {
                        DeleteApplicationPhoto(_oldImagePath);
                    }
                    catch
                    {
                        MessageBox.Show("Товар сохранен, но старый файл изображения не удалось удалить.",
                            "Предупреждение", MessageBoxButton.OK, MessageBoxImage.Warning);
                    }
                }

                DialogResult = true;
                Close();
            }
            catch (Exception ex)
            {
                if (!saved && newImagePath != null)
                {
                    try { DeleteApplicationPhoto(newImagePath); } catch { }
                }

                MessageBox.Show("Не удалось сохранить товар.\n\nПроверьте введенные значения и подключение к базе данных.\n\nПодробности: " + ex.Message,
                    "Ошибка сохранения", MessageBoxButton.OK, MessageBoxImage.Error);
            }
        }

        private string SaveResizedImage(string sourcePath)
        {
            BitmapFrame sourceFrame;
            using (FileStream stream = new FileStream(sourcePath, FileMode.Open, FileAccess.Read, FileShare.Read))
            {
                sourceFrame = BitmapFrame.Create(stream, BitmapCreateOptions.PreservePixelFormat, BitmapCacheOption.OnLoad);
            }

            double scale = Math.Min(1.0, Math.Min(300.0 / sourceFrame.PixelWidth, 200.0 / sourceFrame.PixelHeight));
            TransformedBitmap resized = new TransformedBitmap(
                sourceFrame,
                new ScaleTransform(scale, scale));

            string targetDirectory = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Images", "Products");
            Directory.CreateDirectory(targetDirectory);

            string fileName = Guid.NewGuid().ToString("N") + ".jpg";
            string targetPath = Path.Combine(targetDirectory, fileName);

            JpegBitmapEncoder encoder = new JpegBitmapEncoder { QualityLevel = 90 };
            encoder.Frames.Add(BitmapFrame.Create(resized));

            using (FileStream output = new FileStream(targetPath, FileMode.CreateNew, FileAccess.Write))
            {
                encoder.Save(output);
            }

            return "Images/Products/" + fileName;
        }

        private static bool IsApplicationPhoto(string relativePath)
        {
            return !string.IsNullOrWhiteSpace(relativePath) &&
                   relativePath.Replace('\\', '/').StartsWith("Images/Products/", StringComparison.OrdinalIgnoreCase);
        }

        private static void DeleteApplicationPhoto(string relativePath)
        {
            if (!IsApplicationPhoto(relativePath)) return;

            string normalized = relativePath.Replace('/', Path.DirectorySeparatorChar);
            string fullPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, normalized);

            if (File.Exists(fullPath)) File.Delete(fullPath);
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

        // Строка редактирования остатков в таблице окна.
        public class StockRow
        {
            public int ShoeSize { get; set; }
            public int Quantity { get; set; }
        }

    }
}
