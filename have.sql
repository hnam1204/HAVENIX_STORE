-- ==========================
-- 🔹 1️⃣ XÓA & TẠO LẠI DATABASE
-- ==========================
IF DB_ID('ShopPA') IS NOT NULL
    DROP DATABASE ShopPA;
GO
CREATE DATABASE ShopPA;
GO
USE ShopPA;
GO

-- ==========================
-- 🔹 2️⃣ BẢNG NGƯỜI DÙNG
-- ==========================
CREATE TABLE Users (
    UserID INT IDENTITY(1,1) PRIMARY KEY,
    UserName NVARCHAR(100) NOT NULL,
    Email NVARCHAR(150) UNIQUE NOT NULL,
    PasswordHash NVARCHAR(255) NOT NULL,
    Role NVARCHAR(50) DEFAULT 'Customer',
    IsActive BIT DEFAULT 1,
    LastLogin DATETIME NULL,
    CreatedAt DATETIME DEFAULT GETDATE()
);
CREATE INDEX IX_Users_Email ON Users(Email);

-- ==========================
-- 🔹 3️⃣ BẢNG THÔNG TIN NGƯỜI DÙNG
-- ==========================
CREATE TABLE UserInfo (
    InfoID INT IDENTITY(1,1) PRIMARY KEY,
    UserID INT NOT NULL,
    FullName NVARCHAR(100) NOT NULL,
    Phone NVARCHAR(20),
    Address NVARCHAR(255),
    City NVARCHAR(100),
    PaymentMethod NVARCHAR(100) DEFAULT N'Thanh toán tiền mặt',
    FOREIGN KEY (UserID) REFERENCES Users(UserID)
);

-- ==========================
-- 🔹 4️⃣ BẢNG SẢN PHẨM
-- ==========================
CREATE TABLE Products (
    ProductID INT IDENTITY(1,1) PRIMARY KEY,
    ProductName NVARCHAR(200) NOT NULL,
    Description NVARCHAR(MAX),
    Price DECIMAL(10,2) NOT NULL,
    ImageURL NVARCHAR(255),
    CreatedAt DATETIME DEFAULT GETDATE(),
    UpdatedAt DATETIME NULL
);

-- ==========================
-- 🔹 5️⃣ BẢNG TỒN KHO
-- ==========================
CREATE TABLE Inventory (
    InventoryID INT IDENTITY(1,1) PRIMARY KEY,
    ProductID INT NOT NULL,
    Quantity INT DEFAULT 0,
    LastUpdated DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (ProductID) REFERENCES Products(ProductID)
);

-- ==========================
-- 🔹 6️⃣ BẢNG GIỎ HÀNG
-- ==========================
CREATE TABLE Cart (
    CartID INT IDENTITY(1,1) PRIMARY KEY,
    UserID INT,
    CreatedAt DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (UserID) REFERENCES Users(UserID)
);

-- ==========================
-- 🔹 7️⃣ BẢNG CHI TIẾT GIỎ HÀNG
-- ==========================
CREATE TABLE CartItems (
    CartItemID INT IDENTITY(1,1) PRIMARY KEY,
    CartID INT NOT NULL,
    ProductID INT NOT NULL,
    Quantity INT NOT NULL CHECK (Quantity > 0),
    Price DECIMAL(10,2) NOT NULL,
    CreatedAt DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (CartID) REFERENCES Cart(CartID),
    FOREIGN KEY (ProductID) REFERENCES Products(ProductID)
);

-- ==========================
-- 🔹 8️⃣ BẢNG HÓA ĐƠN (CÓ PaymentMethod)
-- ==========================
CREATE TABLE Orders (
    OrderID INT IDENTITY(1,1) PRIMARY KEY,
    UserID INT NOT NULL,
    OrderDate DATETIME DEFAULT GETDATE(),
    TotalAmount DECIMAL(10,2),
    PaymentMethod NVARCHAR(100) DEFAULT N'Thanh toán tiền mặt',
    Status NVARCHAR(50) DEFAULT 'Pending', -- Pending / Paid / Shipped / Completed / Canceled
    FOREIGN KEY (UserID) REFERENCES Users(UserID)
);

-- ==========================
-- 🔹 9️⃣ BẢNG CHI TIẾT HÓA ĐƠN
-- ==========================
CREATE TABLE OrderDetails (
    OrderDetailID INT IDENTITY(1,1) PRIMARY KEY,
    OrderID INT NOT NULL,
    ProductID INT NOT NULL,
    Quantity INT NOT NULL,
    Price DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (OrderID) REFERENCES Orders(OrderID),
    FOREIGN KEY (ProductID) REFERENCES Products(ProductID)
);

-- ==========================
-- 🔹 🔟 LỊCH SỬ ĐƠN HÀNG
-- ==========================
CREATE TABLE OrderHistory (
    HistoryID INT IDENTITY(1,1) PRIMARY KEY,
    OrderID INT NOT NULL,
    Status NVARCHAR(50) NOT NULL,
    Note NVARCHAR(255) NULL,
    UpdatedAt DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (OrderID) REFERENCES Orders(OrderID)
);

-- ==========================
-- 🔹 TRIGGER GHI LỊCH SỬ TRẠNG THÁI
-- ==========================
GO
CREATE TRIGGER trg_OrderStatusChange
ON Orders
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF UPDATE(Status)
    BEGIN
        INSERT INTO OrderHistory (OrderID, Status, Note, UpdatedAt)
        SELECT i.OrderID, i.Status, N'Tự động ghi khi cập nhật trạng thái', GETDATE()
        FROM inserted i;
    END
END;
GO

-- ==========================
-- 🔹 DỮ LIỆU MẪU
-- ==========================
INSERT INTO Users (UserName, Email, PasswordHash, Role, IsActive)
VALUES 
(N'admin', 'admin@shoppa.vn', '123456', 'Admin', 1),
(N'thuan', 'thuan@example.com', '123456', 'Customer', 1);

INSERT INTO UserInfo (UserID, FullName, Phone, Address, City, PaymentMethod)
VALUES 
(1, N'Quản trị viên', '0900000000', N'123 Đường ABC', N'Hà Nội', N'Thanh toán tiền mặt'),
(2, N'Thuận Nguyễn', '0912345678', N'456 Đường DEF', N'Hồ Chí Minh', N'Chuyển khoản ngân hàng');

INSERT INTO Products (ProductName, Description, Price, ImageURL)
VALUES 
(N'"HAVENIX" LOGO OVERSIZE TEE - NAVY', N'COTTON 2 CHIỀU - 280GSM - BOXY FIT', 299000, N'WHENEVER LOGO OVERSIZE T-SHIRT  NAVY.jpg'),
(N'"HAVENIX" WA POLO SHIRT / GREY', N'VẢI DỆT KIM - 300GSM - REGULAR FIT', 789000, N'WHENEVER WA POLO SHIRT GREY.jpg');

INSERT INTO Inventory (ProductID, Quantity)
VALUES (1, 50), (2, 35);

INSERT INTO Cart (UserID) VALUES (2);
INSERT INTO CartItems (CartID, ProductID, Quantity, Price)
VALUES (1, 1, 2, 299000), (1, 2, 1, 789000);

INSERT INTO Orders (UserID, TotalAmount, PaymentMethod, Status)
VALUES (2, 1387000, N'Chuyển khoản ngân hàng', N'Pending');

INSERT INTO OrderDetails (OrderID, ProductID, Quantity, Price)
VALUES (1, 1, 2, 299000), (1, 2, 1, 789000);

INSERT INTO OrderHistory (OrderID, Status, Note)
VALUES (1, N'Pending', N'Đơn hàng mới được tạo.');
GO

-- ==========================
-- 🔹 KIỂM TRA LẠI KẾT QUẢ
-- ==========================
SELECT OrderID, UserID, TotalAmount, PaymentMethod, Status
FROM Orders
ORDER BY OrderID DESC;

USE ShopPA;
SELECT * FROM Orders;
ALTER TABLE Orders ADD CustomerName NVARCHAR(100), Email NVARCHAR(150), Phone NVARCHAR(20), Address NVARCHAR(255), Note NVARCHAR(255);
ALTER TABLE OrderDetails ADD Size NVARCHAR(50);
