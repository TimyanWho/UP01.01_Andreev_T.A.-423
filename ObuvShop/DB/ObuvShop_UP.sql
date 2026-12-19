/*
  База данных: ObuvShop_UP
  Источник исходных данных: УП СП.zip, папка ПУ/Модуль 1/import.
  Повторяющиеся строки Tovar.xlsx сгруппированы по артикулу в Products,
  а размеры и остатки сохранены в ProductSizes.
  Для строки заказа №7 исходная дата "30.02.2025" некорректна,
  поэтому OrderDate загружается как NULL без выдуманного исправления.
*/
IF DB_ID(N'ObuvShop_UP') IS NULL
BEGIN
    CREATE DATABASE [ObuvShop_UP];
END
GO

USE [ObuvShop_UP];
GO

IF OBJECT_ID(N'dbo.Roles', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Roles
    (
        RoleID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Roles PRIMARY KEY,
        RoleName NVARCHAR(50) NOT NULL CONSTRAINT UQ_Roles_RoleName UNIQUE
    );
END;
GO

IF OBJECT_ID(N'dbo.Users', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Users
    (
        UserID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Users PRIMARY KEY,
        RoleID INT NOT NULL,
        FullName NVARCHAR(150) NOT NULL,
        Login NVARCHAR(100) NOT NULL CONSTRAINT UQ_Users_Login UNIQUE,
        Password NVARCHAR(50) NOT NULL,
        CONSTRAINT FK_Users_Roles FOREIGN KEY (RoleID) REFERENCES dbo.Roles(RoleID)
    );
END;
GO

IF OBJECT_ID(N'dbo.Categories', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Categories
    (
        CategoryID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Categories PRIMARY KEY,
        Name NVARCHAR(100) NOT NULL CONSTRAINT UQ_Categories_Name UNIQUE
    );
END;
GO

IF OBJECT_ID(N'dbo.Manufacturers', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Manufacturers
    (
        ManufacturerID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Manufacturers PRIMARY KEY,
        Name NVARCHAR(100) NOT NULL CONSTRAINT UQ_Manufacturers_Name UNIQUE
    );
END;
GO

IF OBJECT_ID(N'dbo.Suppliers', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Suppliers
    (
        SupplierID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Suppliers PRIMARY KEY,
        Name NVARCHAR(100) NOT NULL CONSTRAINT UQ_Suppliers_Name UNIQUE
    );
END;
GO

IF OBJECT_ID(N'dbo.Units', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Units
    (
        UnitID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Units PRIMARY KEY,
        Name NVARCHAR(30) NOT NULL CONSTRAINT UQ_Units_Name UNIQUE
    );
END;
GO

IF OBJECT_ID(N'dbo.Products', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Products
    (
        ProductID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Products PRIMARY KEY,
        Article NVARCHAR(20) NOT NULL CONSTRAINT UQ_Products_Article UNIQUE,
        ProductName NVARCHAR(100) NOT NULL,
        CategoryID INT NOT NULL,
        Description NVARCHAR(500) NOT NULL,
        ManufacturerID INT NOT NULL,
        SupplierID INT NOT NULL,
        Price DECIMAL(10,2) NOT NULL,
        UnitID INT NOT NULL,
        DiscountPercent DECIMAL(5,2) NOT NULL CONSTRAINT DF_Products_Discount DEFAULT (0),
        ImagePath NVARCHAR(255) NULL,
        CONSTRAINT CK_Products_Price CHECK (Price >= 0),
        CONSTRAINT CK_Products_Discount CHECK (DiscountPercent >= 0 AND DiscountPercent <= 100),
        CONSTRAINT FK_Products_Categories FOREIGN KEY (CategoryID) REFERENCES dbo.Categories(CategoryID),
        CONSTRAINT FK_Products_Manufacturers FOREIGN KEY (ManufacturerID) REFERENCES dbo.Manufacturers(ManufacturerID),
        CONSTRAINT FK_Products_Suppliers FOREIGN KEY (SupplierID) REFERENCES dbo.Suppliers(SupplierID),
        CONSTRAINT FK_Products_Units FOREIGN KEY (UnitID) REFERENCES dbo.Units(UnitID)
    );
END;
GO

IF OBJECT_ID(N'dbo.ProductSizes', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ProductSizes
    (
        ProductSizeID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_ProductSizes PRIMARY KEY,
        ProductID INT NOT NULL,
        ShoeSize INT NOT NULL,
        Quantity INT NOT NULL,
        CONSTRAINT CK_ProductSizes_ShoeSize CHECK (ShoeSize > 0),
        CONSTRAINT CK_ProductSizes_Quantity CHECK (Quantity >= 0),
        CONSTRAINT UQ_ProductSizes_Product_Size UNIQUE (ProductID, ShoeSize),
        CONSTRAINT FK_ProductSizes_Products FOREIGN KEY (ProductID) REFERENCES dbo.Products(ProductID) ON DELETE CASCADE
    );
END;
GO

IF OBJECT_ID(N'dbo.PickupPoints', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.PickupPoints
    (
        PickupPointID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_PickupPoints PRIMARY KEY,
        Address NVARCHAR(200) NOT NULL CONSTRAINT UQ_PickupPoints_Address UNIQUE
    );
END;
GO

IF OBJECT_ID(N'dbo.OrderStatuses', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.OrderStatuses
    (
        StatusID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_OrderStatuses PRIMARY KEY,
        Name NVARCHAR(50) NOT NULL CONSTRAINT UQ_OrderStatuses_Name UNIQUE
    );
END;
GO

IF OBJECT_ID(N'dbo.Orders', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Orders
    (
        OrderID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Orders PRIMARY KEY,
        OrderDate DATE NULL,
        DeliveryDate DATE NULL,
        PickupPointID INT NOT NULL,
        CustomerUserID INT NOT NULL,
        PickupCode INT NOT NULL,
        StatusID INT NOT NULL,
        CONSTRAINT CK_Orders_Dates CHECK (OrderDate IS NULL OR DeliveryDate IS NULL OR DeliveryDate >= OrderDate),
        CONSTRAINT FK_Orders_PickupPoints FOREIGN KEY (PickupPointID) REFERENCES dbo.PickupPoints(PickupPointID),
        CONSTRAINT FK_Orders_Users FOREIGN KEY (CustomerUserID) REFERENCES dbo.Users(UserID),
        CONSTRAINT FK_Orders_OrderStatuses FOREIGN KEY (StatusID) REFERENCES dbo.OrderStatuses(StatusID)
    );
END;
GO

IF OBJECT_ID(N'dbo.OrderItems', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.OrderItems
    (
        OrderItemID INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_OrderItems PRIMARY KEY,
        OrderID INT NOT NULL,
        ProductID INT NOT NULL,
        Quantity INT NOT NULL,
        CONSTRAINT CK_OrderItems_Quantity CHECK (Quantity > 0),
        CONSTRAINT FK_OrderItems_Orders FOREIGN KEY (OrderID) REFERENCES dbo.Orders(OrderID) ON DELETE CASCADE,
        CONSTRAINT FK_OrderItems_Products FOREIGN KEY (ProductID) REFERENCES dbo.Products(ProductID)
    );
END;
GO

SET IDENTITY_INSERT dbo.Roles ON;
IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleID = 1 OR RoleName = N'Гость')
    INSERT INTO dbo.Roles (RoleID, RoleName) VALUES (1, N'Гость');
IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleID = 2 OR RoleName = N'Авторизированный клиент')
    INSERT INTO dbo.Roles (RoleID, RoleName) VALUES (2, N'Авторизированный клиент');
IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleID = 3 OR RoleName = N'Менеджер')
    INSERT INTO dbo.Roles (RoleID, RoleName) VALUES (3, N'Менеджер');
IF NOT EXISTS (SELECT 1 FROM dbo.Roles WHERE RoleID = 4 OR RoleName = N'Администратор')
    INSERT INTO dbo.Roles (RoleID, RoleName) VALUES (4, N'Администратор');
SET IDENTITY_INSERT dbo.Roles OFF;
GO
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Login = N'94d5ous@gmail.com')
    INSERT INTO dbo.Users (RoleID, FullName, Login, Password)
    SELECT RoleID, N'Никифорова Весения Николаевна', N'94d5ous@gmail.com', N'uzWC67'
    FROM dbo.Roles WHERE RoleName = N'Администратор';
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Login = N'uth4iz@mail.com')
    INSERT INTO dbo.Users (RoleID, FullName, Login, Password)
    SELECT RoleID, N'Сазонов Руслан Германович', N'uth4iz@mail.com', N'2L6KZG'
    FROM dbo.Roles WHERE RoleName = N'Администратор';
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Login = N'yzls62@outlook.com')
    INSERT INTO dbo.Users (RoleID, FullName, Login, Password)
    SELECT RoleID, N'Одинцов Серафим Артёмович', N'yzls62@outlook.com', N'JlFRCZ'
    FROM dbo.Roles WHERE RoleName = N'Администратор';
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Login = N'1diph5e@tutanota.com')
    INSERT INTO dbo.Users (RoleID, FullName, Login, Password)
    SELECT RoleID, N'Степанов Михаил Артёмович', N'1diph5e@tutanota.com', N'8ntwUp'
    FROM dbo.Roles WHERE RoleName = N'Менеджер';
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Login = N'tjde7c@yahoo.com')
    INSERT INTO dbo.Users (RoleID, FullName, Login, Password)
    SELECT RoleID, N'Ворсин Петр Евгеньевич', N'tjde7c@yahoo.com', N'YOyhfR'
    FROM dbo.Roles WHERE RoleName = N'Менеджер';
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Login = N'wpmrc3do@tutanota.com')
    INSERT INTO dbo.Users (RoleID, FullName, Login, Password)
    SELECT RoleID, N'Старикова Елена Павловна', N'wpmrc3do@tutanota.com', N'RSbvHv'
    FROM dbo.Roles WHERE RoleName = N'Менеджер';
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Login = N'5d4zbu@tutanota.com')
    INSERT INTO dbo.Users (RoleID, FullName, Login, Password)
    SELECT RoleID, N'Михайлюк Анна Вячеславовна', N'5d4zbu@tutanota.com', N'rwVDh9'
    FROM dbo.Roles WHERE RoleName = N'Авторизированный клиент';
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Login = N'ptec8ym@yahoo.com')
    INSERT INTO dbo.Users (RoleID, FullName, Login, Password)
    SELECT RoleID, N'Ситдикова Елена Анатольевна', N'ptec8ym@yahoo.com', N'LdNyos'
    FROM dbo.Roles WHERE RoleName = N'Авторизированный клиент';
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Login = N'1qz4kw@mail.com')
    INSERT INTO dbo.Users (RoleID, FullName, Login, Password)
    SELECT RoleID, N'Ворсин Петр Евгеньевич', N'1qz4kw@mail.com', N'gynQMT'
    FROM dbo.Roles WHERE RoleName = N'Авторизированный клиент';
IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Login = N'4np6se@mail.com')
    INSERT INTO dbo.Users (RoleID, FullName, Login, Password)
    SELECT RoleID, N'Старикова Елена Павловна', N'4np6se@mail.com', N'AtnDjr'
    FROM dbo.Roles WHERE RoleName = N'Авторизированный клиент';
GO
IF NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Name = N'Женская обувь')
    INSERT INTO dbo.Categories (Name) VALUES (N'Женская обувь');
IF NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE Name = N'Мужская обувь')
    INSERT INTO dbo.Categories (Name) VALUES (N'Мужская обувь');
IF NOT EXISTS (SELECT 1 FROM dbo.Manufacturers WHERE Name = N'Alessio Nesca')
    INSERT INTO dbo.Manufacturers (Name) VALUES (N'Alessio Nesca');
IF NOT EXISTS (SELECT 1 FROM dbo.Manufacturers WHERE Name = N'CROSBY')
    INSERT INTO dbo.Manufacturers (Name) VALUES (N'CROSBY');
IF NOT EXISTS (SELECT 1 FROM dbo.Manufacturers WHERE Name = N'Kari')
    INSERT INTO dbo.Manufacturers (Name) VALUES (N'Kari');
IF NOT EXISTS (SELECT 1 FROM dbo.Manufacturers WHERE Name = N'Marco Tozzi')
    INSERT INTO dbo.Manufacturers (Name) VALUES (N'Marco Tozzi');
IF NOT EXISTS (SELECT 1 FROM dbo.Manufacturers WHERE Name = N'Rieker')
    INSERT INTO dbo.Manufacturers (Name) VALUES (N'Rieker');
IF NOT EXISTS (SELECT 1 FROM dbo.Manufacturers WHERE Name = N'Рос')
    INSERT INTO dbo.Manufacturers (Name) VALUES (N'Рос');
IF NOT EXISTS (SELECT 1 FROM dbo.Suppliers WHERE Name = N'Kari')
    INSERT INTO dbo.Suppliers (Name) VALUES (N'Kari');
IF NOT EXISTS (SELECT 1 FROM dbo.Suppliers WHERE Name = N'Обувь для вас')
    INSERT INTO dbo.Suppliers (Name) VALUES (N'Обувь для вас');
IF NOT EXISTS (SELECT 1 FROM dbo.Units WHERE Name = N'шт.')
    INSERT INTO dbo.Units (Name) VALUES (N'шт.');
GO
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'А112Т4')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'А112Т4', N'Ботинки',
        c.CategoryID, N'Женские Ботинки демисезонные kari', m.ManufacturerID, s.SupplierID,
        4990, u.UnitID, 3, N'Images/1.png'
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'Kari'
      AND s.Name = N'Kari'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'F635R4')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'F635R4', N'Ботинки',
        c.CategoryID, N'Ботинки Marco Tozzi женские демисезонные, размер 39, цвет бежевый', m.ManufacturerID, s.SupplierID,
        3244, u.UnitID, 2, N'Images/2.png'
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'Marco Tozzi'
      AND s.Name = N'Обувь для вас'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'H782T5')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'H782T5', N'Туфли',
        c.CategoryID, N'Туфли kari мужские классика MYZ21AW-450A, размер 43, цвет: черный', m.ManufacturerID, s.SupplierID,
        4499, u.UnitID, 4, N'Images/3.png'
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Мужская обувь'
      AND m.Name = N'Kari'
      AND s.Name = N'Kari'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'G783F5')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'G783F5', N'Ботинки',
        c.CategoryID, N'Мужские ботинки Рос-Обувь кожаные с натуральным мехом', m.ManufacturerID, s.SupplierID,
        5900, u.UnitID, 2, N'Images/4.png'
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Мужская обувь'
      AND m.Name = N'Рос'
      AND s.Name = N'Kari'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'J384T6')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'J384T6', N'Ботинки',
        c.CategoryID, N'B3430/14 Полуботинки мужские Rieker', m.ManufacturerID, s.SupplierID,
        3800, u.UnitID, 2, N'Images/5.png'
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Мужская обувь'
      AND m.Name = N'Rieker'
      AND s.Name = N'Обувь для вас'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'D572U8')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'D572U8', N'Кроссовки',
        c.CategoryID, N'129615-4 Кроссовки мужские', m.ManufacturerID, s.SupplierID,
        4100, u.UnitID, 3, N'Images/6.png'
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Мужская обувь'
      AND m.Name = N'Рос'
      AND s.Name = N'Обувь для вас'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'F572H7')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'F572H7', N'Туфли',
        c.CategoryID, N'Туфли Marco Tozzi женские летние, размер 39, цвет черный', m.ManufacturerID, s.SupplierID,
        2700, u.UnitID, 2, N'Images/7.png'
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'Marco Tozzi'
      AND s.Name = N'Kari'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'D329H3')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'D329H3', N'Полуботинки',
        c.CategoryID, N'Полуботинки Alessio Nesca женские 3-30797-47, размер 37, цвет: бордовый', m.ManufacturerID, s.SupplierID,
        1890, u.UnitID, 4, N'Images/8.png'
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'Alessio Nesca'
      AND s.Name = N'Обувь для вас'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'B320R5')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'B320R5', N'Туфли',
        c.CategoryID, N'Туфли Rieker женские демисезонные, размер 41, цвет коричневый', m.ManufacturerID, s.SupplierID,
        4300, u.UnitID, 2, N'Images/9.jpg'
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'Rieker'
      AND s.Name = N'Kari'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'G432E4')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'G432E4', N'Туфли',
        c.CategoryID, N'Туфли kari женские TR-YR-413017, размер 37, цвет: черный', m.ManufacturerID, s.SupplierID,
        2800, u.UnitID, 3, N'Images/10.jpg'
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'Kari'
      AND s.Name = N'Kari'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'S213E3')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'S213E3', N'Полуботинки',
        c.CategoryID, N'407700/01-01 Полуботинки мужские CROSBY', m.ManufacturerID, s.SupplierID,
        2156, u.UnitID, 3, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Мужская обувь'
      AND m.Name = N'CROSBY'
      AND s.Name = N'Обувь для вас'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'E482R4')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'E482R4', N'Полуботинки',
        c.CategoryID, N'Полуботинки kari женские MYZ20S-149, размер 41, цвет: черный', m.ManufacturerID, s.SupplierID,
        1800, u.UnitID, 2, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'Kari'
      AND s.Name = N'Kari'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'S634B5')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'S634B5', N'Кеды',
        c.CategoryID, N'Кеды Caprice мужские демисезонные, размер 42, цвет черный', m.ManufacturerID, s.SupplierID,
        5500, u.UnitID, 3, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Мужская обувь'
      AND m.Name = N'CROSBY'
      AND s.Name = N'Обувь для вас'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'K345R4')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'K345R4', N'Полуботинки',
        c.CategoryID, N'407700/01-02 Полуботинки мужские CROSBY', m.ManufacturerID, s.SupplierID,
        2100, u.UnitID, 2, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Мужская обувь'
      AND m.Name = N'CROSBY'
      AND s.Name = N'Обувь для вас'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'O754F4')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'O754F4', N'Туфли',
        c.CategoryID, N'Туфли женские демисезонные Rieker артикул 55073-68/37', m.ManufacturerID, s.SupplierID,
        5400, u.UnitID, 4, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'Rieker'
      AND s.Name = N'Обувь для вас'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'G531F4')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'G531F4', N'Ботинки',
        c.CategoryID, N'Ботинки женские зимние ROMER арт. 893167-01 Черный', m.ManufacturerID, s.SupplierID,
        6600, u.UnitID, 12, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'Kari'
      AND s.Name = N'Kari'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'J542F5')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'J542F5', N'Тапочки',
        c.CategoryID, N'Тапочки мужские Арт.70701-55-67син р.41', m.ManufacturerID, s.SupplierID,
        500, u.UnitID, 13, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Мужская обувь'
      AND m.Name = N'Kari'
      AND s.Name = N'Kari'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'B431R5')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'B431R5', N'Ботинки',
        c.CategoryID, N'Мужские кожаные ботинки/мужские ботинки', m.ManufacturerID, s.SupplierID,
        2700, u.UnitID, 2, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Мужская обувь'
      AND m.Name = N'Rieker'
      AND s.Name = N'Обувь для вас'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'P764G4')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'P764G4', N'Туфли',
        c.CategoryID, N'Туфли женские, ARGO, размер 38', m.ManufacturerID, s.SupplierID,
        6800, u.UnitID, 15, N'Images/11.png'
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'CROSBY'
      AND s.Name = N'Kari'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'C436G5')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'C436G5', N'Ботинки',
        c.CategoryID, N'Ботинки женские, ARGO, размер 40', m.ManufacturerID, s.SupplierID,
        10200, u.UnitID, 15, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'Alessio Nesca'
      AND s.Name = N'Kari'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'F427R5')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'F427R5', N'Ботинки',
        c.CategoryID, N'Ботинки на молнии с декоративной пряжкой FRAU', m.ManufacturerID, s.SupplierID,
        11800, u.UnitID, 15, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'Rieker'
      AND s.Name = N'Обувь для вас'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'N457T5')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'N457T5', N'Полуботинки',
        c.CategoryID, N'Полуботинки Ботинки черные зимние, мех', m.ManufacturerID, s.SupplierID,
        4600, u.UnitID, 3, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'CROSBY'
      AND s.Name = N'Kari'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'D364R4')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'D364R4', N'Туфли',
        c.CategoryID, N'Туфли Luiza Belly женские Kate-lazo черные из натуральной замши', m.ManufacturerID, s.SupplierID,
        12400, u.UnitID, 16, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'Kari'
      AND s.Name = N'Kari'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'S326R5')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'S326R5', N'Тапочки',
        c.CategoryID, N'Мужские кожаные тапочки "Профиль С.Дали"', m.ManufacturerID, s.SupplierID,
        9900, u.UnitID, 17, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Мужская обувь'
      AND m.Name = N'CROSBY'
      AND s.Name = N'Обувь для вас'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'L754R4')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'L754R4', N'Полуботинки',
        c.CategoryID, N'Полуботинки kari женские WB2020SS-26, размер 38, цвет: черный', m.ManufacturerID, s.SupplierID,
        1700, u.UnitID, 2, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'Kari'
      AND s.Name = N'Kari'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'M542T5')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'M542T5', N'Кроссовки',
        c.CategoryID, N'Кроссовки мужские TOFA', m.ManufacturerID, s.SupplierID,
        2800, u.UnitID, 18, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Мужская обувь'
      AND m.Name = N'Rieker'
      AND s.Name = N'Обувь для вас'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'D268G5')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'D268G5', N'Туфли',
        c.CategoryID, N'Туфли Rieker женские демисезонные, размер 36, цвет коричневый', m.ManufacturerID, s.SupplierID,
        4399, u.UnitID, 3, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'Rieker'
      AND s.Name = N'Обувь для вас'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'T324F5')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'T324F5', N'Сапоги',
        c.CategoryID, N'Сапоги замша Цвет: синий', m.ManufacturerID, s.SupplierID,
        4699, u.UnitID, 2, N'Images/12.png'
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'CROSBY'
      AND s.Name = N'Kari'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'K358H6')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'K358H6', N'Тапочки',
        c.CategoryID, N'Тапочки мужские син р.41', m.ManufacturerID, s.SupplierID,
        599, u.UnitID, 20, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Мужская обувь'
      AND m.Name = N'Rieker'
      AND s.Name = N'Kari'
      AND u.Name = N'шт.';
IF NOT EXISTS (SELECT 1 FROM dbo.Products WHERE Article = N'H535R5')
    INSERT INTO dbo.Products
        (Article, ProductName, CategoryID, Description, ManufacturerID, SupplierID, Price, UnitID, DiscountPercent, ImagePath)
    SELECT
        N'H535R5', N'Ботинки',
        c.CategoryID, N'Женские Ботинки демисезонные', m.ManufacturerID, s.SupplierID,
        2300, u.UnitID, 2, NULL
    FROM dbo.Categories c
    CROSS JOIN dbo.Manufacturers m
    CROSS JOIN dbo.Suppliers s
    CROSS JOIN dbo.Units u
    WHERE c.Name = N'Женская обувь'
      AND m.Name = N'Rieker'
      AND s.Name = N'Обувь для вас'
      AND u.Name = N'шт.';
GO
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 37, 2
FROM dbo.Products
WHERE Article = N'А112Т4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 37
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 38, 4
FROM dbo.Products
WHERE Article = N'А112Т4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 38
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 38, 5
FROM dbo.Products
WHERE Article = N'F635R4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 38
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 39, 8
FROM dbo.Products
WHERE Article = N'F635R4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 39
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 42, 2
FROM dbo.Products
WHERE Article = N'H782T5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 42
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 43, 3
FROM dbo.Products
WHERE Article = N'H782T5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 43
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 41, 3
FROM dbo.Products
WHERE Article = N'G783F5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 41
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 42, 5
FROM dbo.Products
WHERE Article = N'G783F5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 42
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 42, 6
FROM dbo.Products
WHERE Article = N'J384T6'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 42
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 43, 10
FROM dbo.Products
WHERE Article = N'J384T6'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 43
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 41, 2
FROM dbo.Products
WHERE Article = N'D572U8'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 41
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 44, 4
FROM dbo.Products
WHERE Article = N'D572U8'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 44
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 38, 6
FROM dbo.Products
WHERE Article = N'F572H7'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 38
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 39, 8
FROM dbo.Products
WHERE Article = N'F572H7'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 39
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 37, 4
FROM dbo.Products
WHERE Article = N'D329H3'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 37
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 40, 2
FROM dbo.Products
WHERE Article = N'B320R5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 40
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 41, 4
FROM dbo.Products
WHERE Article = N'B320R5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 41
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 37, 10
FROM dbo.Products
WHERE Article = N'G432E4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 37
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 38, 5
FROM dbo.Products
WHERE Article = N'G432E4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 38
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 41, 3
FROM dbo.Products
WHERE Article = N'S213E3'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 41
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 42, 3
FROM dbo.Products
WHERE Article = N'S213E3'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 42
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 40, 6
FROM dbo.Products
WHERE Article = N'E482R4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 40
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 41, 8
FROM dbo.Products
WHERE Article = N'E482R4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 41
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 42, 0
FROM dbo.Products
WHERE Article = N'S634B5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 42
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 43, 3
FROM dbo.Products
WHERE Article = N'K345R4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 43
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 37, 9
FROM dbo.Products
WHERE Article = N'O754F4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 37
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 38, 9
FROM dbo.Products
WHERE Article = N'O754F4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 38
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 38, 4
FROM dbo.Products
WHERE Article = N'G531F4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 38
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 39, 5
FROM dbo.Products
WHERE Article = N'G531F4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 39
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 41, 0
FROM dbo.Products
WHERE Article = N'J542F5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 41
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 42, 5
FROM dbo.Products
WHERE Article = N'B431R5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 42
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 38, 10
FROM dbo.Products
WHERE Article = N'P764G4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 38
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 39, 5
FROM dbo.Products
WHERE Article = N'P764G4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 39
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 39, 4
FROM dbo.Products
WHERE Article = N'C436G5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 39
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 40, 5
FROM dbo.Products
WHERE Article = N'C436G5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 40
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 37, 5
FROM dbo.Products
WHERE Article = N'F427R5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 37
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 38, 6
FROM dbo.Products
WHERE Article = N'F427R5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 38
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 38, 6
FROM dbo.Products
WHERE Article = N'N457T5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 38
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 39, 7
FROM dbo.Products
WHERE Article = N'N457T5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 39
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 37, 5
FROM dbo.Products
WHERE Article = N'D364R4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 37
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 42, 7
FROM dbo.Products
WHERE Article = N'S326R5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 42
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 43, 8
FROM dbo.Products
WHERE Article = N'S326R5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 43
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 38, 7
FROM dbo.Products
WHERE Article = N'L754R4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 38
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 42, 3
FROM dbo.Products
WHERE Article = N'M542T5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 42
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 36, 6
FROM dbo.Products
WHERE Article = N'D268G5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 36
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 37, 6
FROM dbo.Products
WHERE Article = N'D268G5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 37
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 38, 5
FROM dbo.Products
WHERE Article = N'T324F5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 38
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 41, 2
FROM dbo.Products
WHERE Article = N'K358H6'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 41
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 37, 3
FROM dbo.Products
WHERE Article = N'H535R5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 37
  );
INSERT INTO dbo.ProductSizes (ProductID, ShoeSize, Quantity)
SELECT ProductID, 38, 4
FROM dbo.Products
WHERE Article = N'H535R5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.ProductSizes ps
      WHERE ps.ProductID = dbo.Products.ProductID
        AND ps.ShoeSize = 38
  );
GO
SET IDENTITY_INSERT dbo.PickupPoints ON;
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 1 OR Address = N'420151, г. Лесной, ул. Вишневая, 32')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (1, N'420151, г. Лесной, ул. Вишневая, 32');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 2 OR Address = N'125061, г. Лесной, ул. Подгорная, 8')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (2, N'125061, г. Лесной, ул. Подгорная, 8');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 3 OR Address = N'630370, г. Лесной, ул. Шоссейная, 24')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (3, N'630370, г. Лесной, ул. Шоссейная, 24');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 4 OR Address = N'400562, г. Лесной, ул. Зеленая, 32')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (4, N'400562, г. Лесной, ул. Зеленая, 32');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 5 OR Address = N'614510, г. Лесной, ул. Маяковского, 47')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (5, N'614510, г. Лесной, ул. Маяковского, 47');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 6 OR Address = N'410542, г. Лесной, ул. Светлая, 46')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (6, N'410542, г. Лесной, ул. Светлая, 46');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 7 OR Address = N'620839, г. Лесной, ул. Цветочная, 8')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (7, N'620839, г. Лесной, ул. Цветочная, 8');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 8 OR Address = N'443890, г. Лесной, ул. Коммунистическая, 1')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (8, N'443890, г. Лесной, ул. Коммунистическая, 1');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 9 OR Address = N'603379, г. Лесной, ул. Спортивная, 46')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (9, N'603379, г. Лесной, ул. Спортивная, 46');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 10 OR Address = N'603721, г. Лесной, ул. Гоголя, 41')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (10, N'603721, г. Лесной, ул. Гоголя, 41');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 11 OR Address = N'410172, г. Лесной, ул. Северная, 13')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (11, N'410172, г. Лесной, ул. Северная, 13');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 12 OR Address = N'614611, г. Лесной, ул. Молодежная, 50')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (12, N'614611, г. Лесной, ул. Молодежная, 50');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 13 OR Address = N'454311, г.Лесной, ул. Новая, 19')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (13, N'454311, г.Лесной, ул. Новая, 19');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 14 OR Address = N'660007, г.Лесной, ул. Октябрьская, 19')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (14, N'660007, г.Лесной, ул. Октябрьская, 19');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 15 OR Address = N'603036, г. Лесной, ул. Садовая, 4')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (15, N'603036, г. Лесной, ул. Садовая, 4');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 16 OR Address = N'394060, г.Лесной, ул. Фрунзе, 43')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (16, N'394060, г.Лесной, ул. Фрунзе, 43');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 17 OR Address = N'410661, г. Лесной, ул. Школьная, 50')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (17, N'410661, г. Лесной, ул. Школьная, 50');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 18 OR Address = N'625590, г. Лесной, ул. Коммунистическая, 20')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (18, N'625590, г. Лесной, ул. Коммунистическая, 20');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 19 OR Address = N'625683, г. Лесной, ул. 8 Марта')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (19, N'625683, г. Лесной, ул. 8 Марта');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 20 OR Address = N'450983, г.Лесной, ул. Комсомольская, 26')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (20, N'450983, г.Лесной, ул. Комсомольская, 26');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 21 OR Address = N'394782, г. Лесной, ул. Чехова, 3')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (21, N'394782, г. Лесной, ул. Чехова, 3');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 22 OR Address = N'603002, г. Лесной, ул. Дзержинского, 28')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (22, N'603002, г. Лесной, ул. Дзержинского, 28');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 23 OR Address = N'450558, г. Лесной, ул. Набережная, 30')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (23, N'450558, г. Лесной, ул. Набережная, 30');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 24 OR Address = N'344288, г. Лесной, ул. Чехова, 1')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (24, N'344288, г. Лесной, ул. Чехова, 1');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 25 OR Address = N'614164, г.Лесной,  ул. Степная, 30')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (25, N'614164, г.Лесной,  ул. Степная, 30');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 26 OR Address = N'394242, г. Лесной, ул. Коммунистическая, 43')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (26, N'394242, г. Лесной, ул. Коммунистическая, 43');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 27 OR Address = N'660540, г. Лесной, ул. Солнечная, 25')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (27, N'660540, г. Лесной, ул. Солнечная, 25');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 28 OR Address = N'125837, г. Лесной, ул. Шоссейная, 40')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (28, N'125837, г. Лесной, ул. Шоссейная, 40');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 29 OR Address = N'125703, г. Лесной, ул. Партизанская, 49')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (29, N'125703, г. Лесной, ул. Партизанская, 49');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 30 OR Address = N'625283, г. Лесной, ул. Победы, 46')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (30, N'625283, г. Лесной, ул. Победы, 46');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 31 OR Address = N'614753, г. Лесной, ул. Полевая, 35')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (31, N'614753, г. Лесной, ул. Полевая, 35');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 32 OR Address = N'426030, г. Лесной, ул. Маяковского, 44')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (32, N'426030, г. Лесной, ул. Маяковского, 44');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 33 OR Address = N'450375, г. Лесной ул. Клубная, 44')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (33, N'450375, г. Лесной ул. Клубная, 44');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 34 OR Address = N'625560, г. Лесной, ул. Некрасова, 12')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (34, N'625560, г. Лесной, ул. Некрасова, 12');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 35 OR Address = N'630201, г. Лесной, ул. Комсомольская, 17')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (35, N'630201, г. Лесной, ул. Комсомольская, 17');
IF NOT EXISTS (SELECT 1 FROM dbo.PickupPoints WHERE PickupPointID = 36 OR Address = N'190949, г. Лесной, ул. Мичурина, 26')
    INSERT INTO dbo.PickupPoints (PickupPointID, Address) VALUES (36, N'190949, г. Лесной, ул. Мичурина, 26');
SET IDENTITY_INSERT dbo.PickupPoints OFF;
GO
IF NOT EXISTS (SELECT 1 FROM dbo.OrderStatuses WHERE Name = N'Завершен')
    INSERT INTO dbo.OrderStatuses (Name) VALUES (N'Завершен');
IF NOT EXISTS (SELECT 1 FROM dbo.OrderStatuses WHERE Name = N'Новый')
    INSERT INTO dbo.OrderStatuses (Name) VALUES (N'Новый');
GO
SET IDENTITY_INSERT dbo.Orders ON;
IF NOT EXISTS (SELECT 1 FROM dbo.Orders WHERE OrderID = 1)
    INSERT INTO dbo.Orders (OrderID, OrderDate, DeliveryDate, PickupPointID, CustomerUserID, PickupCode, StatusID)
    SELECT 1,
           N'2025-02-27' ,
           N'2025-04-20' ,
           1,
           u.UserID,
           901,
           st.StatusID
    FROM dbo.Users u
    CROSS JOIN dbo.OrderStatuses st
    WHERE u.FullName = N'Степанов Михаил Артёмович'
      AND st.Name = N'Завершен';
IF NOT EXISTS (SELECT 1 FROM dbo.Orders WHERE OrderID = 2)
    INSERT INTO dbo.Orders (OrderID, OrderDate, DeliveryDate, PickupPointID, CustomerUserID, PickupCode, StatusID)
    SELECT 2,
           N'2022-09-28' ,
           N'2025-04-21' ,
           11,
           u.UserID,
           902,
           st.StatusID
    FROM dbo.Users u
    CROSS JOIN dbo.OrderStatuses st
    WHERE u.FullName = N'Никифорова Весения Николаевна'
      AND st.Name = N'Завершен';
IF NOT EXISTS (SELECT 1 FROM dbo.Orders WHERE OrderID = 3)
    INSERT INTO dbo.Orders (OrderID, OrderDate, DeliveryDate, PickupPointID, CustomerUserID, PickupCode, StatusID)
    SELECT 3,
           N'2025-03-21' ,
           N'2025-04-22' ,
           2,
           u.UserID,
           903,
           st.StatusID
    FROM dbo.Users u
    CROSS JOIN dbo.OrderStatuses st
    WHERE u.FullName = N'Сазонов Руслан Германович'
      AND st.Name = N'Завершен';
IF NOT EXISTS (SELECT 1 FROM dbo.Orders WHERE OrderID = 4)
    INSERT INTO dbo.Orders (OrderID, OrderDate, DeliveryDate, PickupPointID, CustomerUserID, PickupCode, StatusID)
    SELECT 4,
           N'2025-02-20' ,
           N'2025-04-23' ,
           11,
           u.UserID,
           904,
           st.StatusID
    FROM dbo.Users u
    CROSS JOIN dbo.OrderStatuses st
    WHERE u.FullName = N'Одинцов Серафим Артёмович'
      AND st.Name = N'Завершен';
IF NOT EXISTS (SELECT 1 FROM dbo.Orders WHERE OrderID = 5)
    INSERT INTO dbo.Orders (OrderID, OrderDate, DeliveryDate, PickupPointID, CustomerUserID, PickupCode, StatusID)
    SELECT 5,
           N'2025-03-17' ,
           N'2025-04-24' ,
           2,
           u.UserID,
           905,
           st.StatusID
    FROM dbo.Users u
    CROSS JOIN dbo.OrderStatuses st
    WHERE u.FullName = N'Степанов Михаил Артёмович'
      AND st.Name = N'Завершен';
IF NOT EXISTS (SELECT 1 FROM dbo.Orders WHERE OrderID = 6)
    INSERT INTO dbo.Orders (OrderID, OrderDate, DeliveryDate, PickupPointID, CustomerUserID, PickupCode, StatusID)
    SELECT 6,
           N'2025-03-01' ,
           N'2025-04-25' ,
           15,
           u.UserID,
           906,
           st.StatusID
    FROM dbo.Users u
    CROSS JOIN dbo.OrderStatuses st
    WHERE u.FullName = N'Никифорова Весения Николаевна'
      AND st.Name = N'Завершен';
IF NOT EXISTS (SELECT 1 FROM dbo.Orders WHERE OrderID = 7)
    INSERT INTO dbo.Orders (OrderID, OrderDate, DeliveryDate, PickupPointID, CustomerUserID, PickupCode, StatusID)
    SELECT 7,
           NULL ,
           N'2025-04-26' ,
           3,
           u.UserID,
           907,
           st.StatusID
    FROM dbo.Users u
    CROSS JOIN dbo.OrderStatuses st
    WHERE u.FullName = N'Сазонов Руслан Германович'
      AND st.Name = N'Завершен';
IF NOT EXISTS (SELECT 1 FROM dbo.Orders WHERE OrderID = 8)
    INSERT INTO dbo.Orders (OrderID, OrderDate, DeliveryDate, PickupPointID, CustomerUserID, PickupCode, StatusID)
    SELECT 8,
           N'2025-03-31' ,
           N'2025-04-27' ,
           19,
           u.UserID,
           908,
           st.StatusID
    FROM dbo.Users u
    CROSS JOIN dbo.OrderStatuses st
    WHERE u.FullName = N'Одинцов Серафим Артёмович'
      AND st.Name = N'Новый';
IF NOT EXISTS (SELECT 1 FROM dbo.Orders WHERE OrderID = 9)
    INSERT INTO dbo.Orders (OrderID, OrderDate, DeliveryDate, PickupPointID, CustomerUserID, PickupCode, StatusID)
    SELECT 9,
           N'2025-04-02' ,
           N'2025-04-28' ,
           5,
           u.UserID,
           909,
           st.StatusID
    FROM dbo.Users u
    CROSS JOIN dbo.OrderStatuses st
    WHERE u.FullName = N'Степанов Михаил Артёмович'
      AND st.Name = N'Новый';
IF NOT EXISTS (SELECT 1 FROM dbo.Orders WHERE OrderID = 10)
    INSERT INTO dbo.Orders (OrderID, OrderDate, DeliveryDate, PickupPointID, CustomerUserID, PickupCode, StatusID)
    SELECT 10,
           N'2025-04-03' ,
           N'2025-04-29' ,
           19,
           u.UserID,
           910,
           st.StatusID
    FROM dbo.Users u
    CROSS JOIN dbo.OrderStatuses st
    WHERE u.FullName = N'Степанов Михаил Артёмович'
      AND st.Name = N'Новый';
SET IDENTITY_INSERT dbo.Orders OFF;
GO
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 1, p.ProductID, 2
FROM dbo.Products p
WHERE p.Article = N'А112Т4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 1
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 1, p.ProductID, 2
FROM dbo.Products p
WHERE p.Article = N'F635R4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 1
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 2, p.ProductID, 1
FROM dbo.Products p
WHERE p.Article = N'H782T5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 2
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 2, p.ProductID, 1
FROM dbo.Products p
WHERE p.Article = N'G783F5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 2
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 3, p.ProductID, 10
FROM dbo.Products p
WHERE p.Article = N'J384T6'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 3
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 3, p.ProductID, 10
FROM dbo.Products p
WHERE p.Article = N'D572U8'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 3
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 4, p.ProductID, 5
FROM dbo.Products p
WHERE p.Article = N'F572H7'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 4
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 4, p.ProductID, 4
FROM dbo.Products p
WHERE p.Article = N'D329H3'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 4
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 5, p.ProductID, 2
FROM dbo.Products p
WHERE p.Article = N'А112Т4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 5
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 5, p.ProductID, 2
FROM dbo.Products p
WHERE p.Article = N'F635R4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 5
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 6, p.ProductID, 1
FROM dbo.Products p
WHERE p.Article = N'H782T5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 6
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 6, p.ProductID, 1
FROM dbo.Products p
WHERE p.Article = N'G783F5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 6
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 7, p.ProductID, 10
FROM dbo.Products p
WHERE p.Article = N'J384T6'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 7
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 7, p.ProductID, 10
FROM dbo.Products p
WHERE p.Article = N'D572U8'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 7
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 8, p.ProductID, 5
FROM dbo.Products p
WHERE p.Article = N'F572H7'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 8
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 8, p.ProductID, 4
FROM dbo.Products p
WHERE p.Article = N'D329H3'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 8
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 9, p.ProductID, 5
FROM dbo.Products p
WHERE p.Article = N'B320R5'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 9
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 9, p.ProductID, 1
FROM dbo.Products p
WHERE p.Article = N'G432E4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 9
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 10, p.ProductID, 5
FROM dbo.Products p
WHERE p.Article = N'S213E3'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 10
        AND oi.ProductID = p.ProductID
  );
INSERT INTO dbo.OrderItems (OrderID, ProductID, Quantity)
SELECT 10, p.ProductID, 5
FROM dbo.Products p
WHERE p.Article = N'E482R4'
  AND NOT EXISTS
  (
      SELECT 1
      FROM dbo.OrderItems oi
      WHERE oi.OrderID = 10
        AND oi.ProductID = p.ProductID
  );
GO
/* Контрольные запросы после импорта */
SELECT COUNT(*) AS ProductCount FROM dbo.Products;
SELECT COUNT(*) AS ProductSizeRows FROM dbo.ProductSizes;
SELECT COUNT(*) AS UserCount FROM dbo.Users;
SELECT COUNT(*) AS PickupPointCount FROM dbo.PickupPoints;
SELECT COUNT(*) AS OrderCount FROM dbo.Orders;
SELECT COUNT(*) AS OrderItemCount FROM dbo.OrderItems;
GO
