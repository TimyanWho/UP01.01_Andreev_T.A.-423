using System;
using System.Linq;
using System.Windows;
using ObuvShop;

namespace ObuvShop.Windows
{
    public partial class LoginWindow : Window
    {
        public LoginWindow()
        {
            InitializeComponent();
            LoginTextBox.Focus();
        }

        private void Login_Click(object sender, RoutedEventArgs e)
        {
            string login = LoginTextBox.Text.Trim();
            string password = PasswordInput.Password;

            if (string.IsNullOrWhiteSpace(login) || string.IsNullOrWhiteSpace(password))
            {
                MessageBox.Show("Введите логин и пароль.", "Не заполнены данные",
                    MessageBoxButton.OK, MessageBoxImage.Warning);
                return;
            }

            try
            {
                Users currentUser = Core.Context.Users.FirstOrDefault(
                    user => user.Login == login && user.Password == password);

                if (currentUser == null)
                {
                    MessageBox.Show("Пользователь с таким логином и паролем не найден. Проверьте введенные данные.",
                        "Ошибка авторизации", MessageBoxButton.OK, MessageBoxImage.Error);
                    return;
                }

                string roleName = Core.Context.Roles
                    .Where(role => role.RoleID == currentUser.RoleID)
                    .Select(role => role.RoleName)
                    .FirstOrDefault();

                MainWindow mainWindow = new MainWindow(currentUser, roleName);
                mainWindow.Show();
                Close();
            }
            catch (Exception ex)
            {
                MessageBox.Show(
                    "Не удалось выполнить вход в систему.\n\nПроверьте, что база ObuvShop_UP создана скриптом и имя SQL Server указано в App.config.\n\nПодробности: " + ex.Message,
                    "Ошибка подключения к базе данных", MessageBoxButton.OK, MessageBoxImage.Error);
            }
        }

        private void Guest_Click(object sender, RoutedEventArgs e)
        {
            MainWindow mainWindow = new MainWindow(null, "Гость");
            mainWindow.Show();
            Close();
        }
    }
}
