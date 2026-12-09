/* ============================================================================
   PROJECT     : Toko Handphone (LKS ITSSB Practice Schema & Seed)
   DIALECT     : Microsoft T-SQL (SQL Server)
   FILE        : init_and_seed_toko_handphone.sql
   DESCRIPTION : Modular database initialization, relational schema, constraints,
                 indexes, and initial seed data including stock & transactions.
   ============================================================================ */

SET NOCOUNT ON;
SET XACT_ABORT ON;

/* ============================================================================
   MODULE 1: DATABASE INITIALIZATION
   ============================================================================ */
IF DB_ID(N'toko-handphone') IS NULL
BEGIN
    EXEC(N'CREATE DATABASE [toko-handphone];');
END
GO

USE [toko-handphone];
GO

/* ============================================================================
   MODULE 2: SCHEMA & TABLES (DDL)
   Order respects foreign key dependencies:
   1. roles
   2. users
   3. brands
   4. categories
   5. products (includes current stock & reorder threshold)
   6. stock_movements (audit log every stock change)
   7. customers
   8. transactions (sales header)
   9. transaction_items (sales line items)
   ============================================================================ */

-- 2.1 Roles
IF OBJECT_ID(N'dbo.roles', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.roles (
        role_id         INT IDENTITY(1,1) NOT NULL,
        role_name       NVARCHAR(50)      NOT NULL,
        description     NVARCHAR(200)     NULL,
        created_at      DATETIME2(0)      NOT NULL CONSTRAINT DF_roles_created_at DEFAULT SYSDATETIME(),

        CONSTRAINT PK_roles PRIMARY KEY CLUSTERED (role_id),
        CONSTRAINT UQ_roles_role_name UNIQUE (role_name)
    );
END
GO

-- 2.2 Users
IF OBJECT_ID(N'dbo.users', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.users (
        user_id         INT IDENTITY(1,1) NOT NULL,
        role_id         INT               NOT NULL,
        username        NVARCHAR(50)      NOT NULL,
        password_hash   NVARCHAR(255)     NOT NULL,
        full_name       NVARCHAR(100)     NOT NULL,
        phone           NVARCHAR(25)      NULL,
        is_active       BIT               NOT NULL CONSTRAINT DF_users_is_active DEFAULT (1),
        created_at      DATETIME2(0)      NOT NULL CONSTRAINT DF_users_created_at DEFAULT SYSDATETIME(),
        updated_at      DATETIME2(0)      NULL,

        CONSTRAINT PK_users PRIMARY KEY CLUSTERED (user_id),
        CONSTRAINT UQ_users_username UNIQUE (username),
        CONSTRAINT FK_users_roles FOREIGN KEY (role_id) REFERENCES dbo.roles (role_id)
    );
END
GO

-- 2.3 Brands
IF OBJECT_ID(N'dbo.brands', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.brands (
        brand_id        INT IDENTITY(1,1) NOT NULL,
        brand_name      NVARCHAR(80)      NOT NULL,
        is_active       BIT               NOT NULL CONSTRAINT DF_brands_is_active DEFAULT (1),

        CONSTRAINT PK_brands PRIMARY KEY CLUSTERED (brand_id),
        CONSTRAINT UQ_brands_brand_name UNIQUE (brand_name)
    );
END
GO

-- 2.4 Categories
IF OBJECT_ID(N'dbo.categories', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.categories (
        category_id     INT IDENTITY(1,1) NOT NULL,
        category_name   NVARCHAR(80)      NOT NULL,
        description     NVARCHAR(200)     NULL,

        CONSTRAINT PK_categories PRIMARY KEY CLUSTERED (category_id),
        CONSTRAINT UQ_categories_category_name UNIQUE (category_name)
    );
END
GO

-- 2.5 Products (Handphone & Aksesoris + Stock)
IF OBJECT_ID(N'dbo.products', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.products (
        product_id      INT IDENTITY(1,1) NOT NULL,
        sku             NVARCHAR(40)      NOT NULL,
        product_name    NVARCHAR(150)     NOT NULL,
        brand_id        INT               NOT NULL,
        category_id     INT               NOT NULL,
        spec_summary    NVARCHAR(255)     NULL,
        cost_price      DECIMAL(18,2)     NOT NULL,
        sell_price      DECIMAL(18,2)     NOT NULL,
        stock_qty       INT               NOT NULL CONSTRAINT DF_products_stock_qty DEFAULT (0),
        min_stock_qty   INT               NOT NULL CONSTRAINT DF_products_min_stock_qty DEFAULT (2),
        is_active       BIT               NOT NULL CONSTRAINT DF_products_is_active DEFAULT (1),
        created_at      DATETIME2(0)      NOT NULL CONSTRAINT DF_products_created_at DEFAULT SYSDATETIME(),
        updated_at      DATETIME2(0)      NULL,

        CONSTRAINT PK_products PRIMARY KEY CLUSTERED (product_id),
        CONSTRAINT UQ_products_sku UNIQUE (sku),
        CONSTRAINT FK_products_brands FOREIGN KEY (brand_id) REFERENCES dbo.brands (brand_id),
        CONSTRAINT FK_products_categories FOREIGN KEY (category_id) REFERENCES dbo.categories (category_id),
        CONSTRAINT CK_products_cost_price CHECK (cost_price >= 0),
        CONSTRAINT CK_products_sell_price CHECK (sell_price >= 0),
        CONSTRAINT CK_products_stock_qty CHECK (stock_qty >= 0),
        CONSTRAINT CK_products_min_stock_qty CHECK (min_stock_qty >= 0)
    );
END
GO

-- 2.6 Stock Movements (Audit trail restock, sale, adjustment, return)
IF OBJECT_ID(N'dbo.stock_movements', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.stock_movements (
        movement_id     INT IDENTITY(1,1) NOT NULL,
        product_id      INT               NOT NULL,
        user_id         INT               NOT NULL,
        movement_type   VARCHAR(15)       NOT NULL, -- IN, OUT, ADJUST
        qty_change      INT               NOT NULL, -- positive for IN, negative for OUT, signed for ADJUST
        stock_before    INT               NOT NULL,
        stock_after     INT               NOT NULL,
        reference_code  NVARCHAR(60)      NULL,
        notes           NVARCHAR(255)     NULL,
        created_at      DATETIME2(0)      NOT NULL CONSTRAINT DF_stock_movements_created_at DEFAULT SYSDATETIME(),

        CONSTRAINT PK_stock_movements PRIMARY KEY CLUSTERED (movement_id),
        CONSTRAINT FK_stock_movements_products FOREIGN KEY (product_id) REFERENCES dbo.products (product_id),
        CONSTRAINT FK_stock_movements_users FOREIGN KEY (user_id) REFERENCES dbo.users (user_id),
        CONSTRAINT CK_stock_movements_type CHECK (movement_type IN ('IN', 'OUT', 'ADJUST')),
        CONSTRAINT CK_stock_movements_stock_after CHECK (stock_after >= 0)
    );
END
GO

-- 2.7 Customers
IF OBJECT_ID(N'dbo.customers', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.customers (
        customer_id     INT IDENTITY(1,1) NOT NULL,
        customer_code   NVARCHAR(30)      NOT NULL,
        full_name       NVARCHAR(120)     NOT NULL,
        phone           NVARCHAR(25)      NULL,
        email           NVARCHAR(120)     NULL,
        address         NVARCHAR(255)     NULL,
        created_at      DATETIME2(0)      NOT NULL CONSTRAINT DF_customers_created_at DEFAULT SYSDATETIME(),

        CONSTRAINT PK_customers PRIMARY KEY CLUSTERED (customer_id),
        CONSTRAINT UQ_customers_customer_code UNIQUE (customer_code)
    );
END
GO

-- 2.8 Transactions (Sales Header)
IF OBJECT_ID(N'dbo.transactions', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.transactions (
        transaction_id      INT IDENTITY(1,1) NOT NULL,
        invoice_no          NVARCHAR(40)      NOT NULL,
        cashier_user_id     INT               NOT NULL,
        customer_id         INT               NULL,
        transaction_date    DATETIME2(0)      NOT NULL CONSTRAINT DF_transactions_date DEFAULT SYSDATETIME(),
        payment_method      VARCHAR(20)       NOT NULL, -- CASH, TRANSFER, QRIS, DEBIT
        subtotal_amount     DECIMAL(18,2)     NOT NULL CONSTRAINT DF_transactions_subtotal DEFAULT (0),
        discount_amount     DECIMAL(18,2)     NOT NULL CONSTRAINT DF_transactions_discount DEFAULT (0),
        grand_total         DECIMAL(18,2)     NOT NULL CONSTRAINT DF_transactions_grand_total DEFAULT (0),
        paid_amount         DECIMAL(18,2)     NOT NULL CONSTRAINT DF_transactions_paid DEFAULT (0),
        change_amount       DECIMAL(18,2)     NOT NULL CONSTRAINT DF_transactions_change DEFAULT (0),
        status              VARCHAR(15)       NOT NULL CONSTRAINT DF_transactions_status DEFAULT ('COMPLETED'), -- COMPLETED, VOID

        CONSTRAINT PK_transactions PRIMARY KEY CLUSTERED (transaction_id),
        CONSTRAINT UQ_transactions_invoice_no UNIQUE (invoice_no),
        CONSTRAINT FK_transactions_users FOREIGN KEY (cashier_user_id) REFERENCES dbo.users (user_id),
        CONSTRAINT FK_transactions_customers FOREIGN KEY (customer_id) REFERENCES dbo.customers (customer_id),
        CONSTRAINT CK_transactions_payment_method CHECK (payment_method IN ('CASH', 'TRANSFER', 'QRIS', 'DEBIT')),
        CONSTRAINT CK_transactions_status CHECK (status IN ('COMPLETED', 'VOID')),
        CONSTRAINT CK_transactions_amounts CHECK (
            subtotal_amount >= 0
            AND discount_amount >= 0
            AND discount_amount <= subtotal_amount
            AND grand_total >= 0
            AND paid_amount >= 0
            AND change_amount >= 0
        )
    );
END
GO

-- 2.9 Transaction Items (Sales Detail)
IF OBJECT_ID(N'dbo.transaction_items', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.transaction_items (
        item_id             INT IDENTITY(1,1) NOT NULL,
        transaction_id      INT               NOT NULL,
        product_id          INT               NOT NULL,
        qty                 INT               NOT NULL,
        unit_price          DECIMAL(18,2)     NOT NULL,
        discount_per_item   DECIMAL(18,2)     NOT NULL CONSTRAINT DF_tx_items_discount DEFAULT (0),
        line_total          DECIMAL(18,2)     NOT NULL,

        CONSTRAINT PK_transaction_items PRIMARY KEY CLUSTERED (item_id),
        CONSTRAINT FK_tx_items_transactions FOREIGN KEY (transaction_id) REFERENCES dbo.transactions (transaction_id) ON DELETE CASCADE,
        CONSTRAINT FK_tx_items_products FOREIGN KEY (product_id) REFERENCES dbo.products (product_id),
        CONSTRAINT CK_tx_items_qty CHECK (qty > 0),
        CONSTRAINT CK_tx_items_prices CHECK (unit_price >= 0 AND discount_per_item >= 0 AND line_total >= 0)
    );
END
GO

/* ============================================================================
   MODULE 3: INDEXES FOR QUERY & REPORT PERFORMANCE
   ============================================================================ */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_products_brand_category' AND object_id = OBJECT_ID(N'dbo.products'))
    CREATE NONCLUSTERED INDEX IX_products_brand_category ON dbo.products (brand_id, category_id) INCLUDE (product_name, sell_price, stock_qty);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_stock_movements_product_date' AND object_id = OBJECT_ID(N'dbo.stock_movements'))
    CREATE NONCLUSTERED INDEX IX_stock_movements_product_date ON dbo.stock_movements (product_id, created_at DESC);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_transactions_date_status' AND object_id = OBJECT_ID(N'dbo.transactions'))
    CREATE NONCLUSTERED INDEX IX_transactions_date_status ON dbo.transactions (transaction_date DESC, status) INCLUDE (cashier_user_id, grand_total);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_tx_items_transaction' AND object_id = OBJECT_ID(N'dbo.transaction_items'))
    CREATE NONCLUSTERED INDEX IX_tx_items_transaction ON dbo.transaction_items (transaction_id) INCLUDE (product_id, qty, line_total);
GO

/* ============================================================================
   MODULE 4: SEED DATA (IDEMPOTENT & TRANSACTIONAL)
   ============================================================================ */
BEGIN TRY
    BEGIN TRANSACTION;

    -- 4.1 Seed Roles
    IF NOT EXISTS (SELECT 1 FROM dbo.roles WHERE role_name = N'Admin')
        INSERT INTO dbo.roles (role_name, description) VALUES (N'Admin', N'Full system access, master data, users, and reports');

    IF NOT EXISTS (SELECT 1 FROM dbo.roles WHERE role_name = N'Kasir')
        INSERT INTO dbo.roles (role_name, description) VALUES (N'Kasir', N'Point of sale transactions and product stock lookup');

    IF NOT EXISTS (SELECT 1 FROM dbo.roles WHERE role_name = N'Gudang')
        INSERT INTO dbo.roles (role_name, description) VALUES (N'Gudang', N'Stock receiving, restock movements, and inventory check');

    DECLARE @RoleAdmin INT = (SELECT role_id FROM dbo.roles WHERE role_name = N'Admin');
    DECLARE @RoleKasir INT = (SELECT role_id FROM dbo.roles WHERE role_name = N'Kasir');
    DECLARE @RoleGudang INT = (SELECT role_id FROM dbo.roles WHERE role_name = N'Gudang');

    -- 4.2 Seed Users (sample hashes for local practice only)
    IF NOT EXISTS (SELECT 1 FROM dbo.users WHERE username = N'admin')
        INSERT INTO dbo.users (role_id, username, password_hash, full_name, phone, is_active)
        VALUES (@RoleAdmin, N'admin', N'HASH_ADMIN_123', N'Bima Pratama', N'081234567801', 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.users WHERE username = N'kasir1')
        INSERT INTO dbo.users (role_id, username, password_hash, full_name, phone, is_active)
        VALUES (@RoleKasir, N'kasir1', N'HASH_KASIR_123', N'Salsa Maharani', N'081234567802', 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.users WHERE username = N'gudang1')
        INSERT INTO dbo.users (role_id, username, password_hash, full_name, phone, is_active)
        VALUES (@RoleGudang, N'gudang1', N'HASH_GUDANG_123', N'Raka Wijaya', N'081234567803', 1);

    DECLARE @UserAdmin INT = (SELECT user_id FROM dbo.users WHERE username = N'admin');
    DECLARE @UserKasir INT = (SELECT user_id FROM dbo.users WHERE username = N'kasir1');
    DECLARE @UserGudang INT = (SELECT user_id FROM dbo.users WHERE username = N'gudang1');

    -- 4.3 Seed Brands
    IF NOT EXISTS (SELECT 1 FROM dbo.brands WHERE brand_name = N'Samsung')
        INSERT INTO dbo.brands (brand_name) VALUES (N'Samsung');
    IF NOT EXISTS (SELECT 1 FROM dbo.brands WHERE brand_name = N'Xiaomi')
        INSERT INTO dbo.brands (brand_name) VALUES (N'Xiaomi');
    IF NOT EXISTS (SELECT 1 FROM dbo.brands WHERE brand_name = N'Apple')
        INSERT INTO dbo.brands (brand_name) VALUES (N'Apple');
    IF NOT EXISTS (SELECT 1 FROM dbo.brands WHERE brand_name = N'OPPO')
        INSERT INTO dbo.brands (brand_name) VALUES (N'OPPO');
    IF NOT EXISTS (SELECT 1 FROM dbo.brands WHERE brand_name = N'Anker')
        INSERT INTO dbo.brands (brand_name) VALUES (N'Anker');

    DECLARE @BrandSamsung INT = (SELECT brand_id FROM dbo.brands WHERE brand_name = N'Samsung');
    DECLARE @BrandXiaomi INT = (SELECT brand_id FROM dbo.brands WHERE brand_name = N'Xiaomi');
    DECLARE @BrandApple INT = (SELECT brand_id FROM dbo.brands WHERE brand_name = N'Apple');
    DECLARE @BrandOppo INT = (SELECT brand_id FROM dbo.brands WHERE brand_name = N'OPPO');
    DECLARE @BrandAnker INT = (SELECT brand_id FROM dbo.brands WHERE brand_name = N'Anker');

    -- 4.4 Seed Categories
    IF NOT EXISTS (SELECT 1 FROM dbo.categories WHERE category_name = N'Smartphone')
        INSERT INTO dbo.categories (category_name, description) VALUES (N'Smartphone', N'Unit handphone baru bergaransi resmi');
    IF NOT EXISTS (SELECT 1 FROM dbo.categories WHERE category_name = N'Charger & Power')
        INSERT INTO dbo.categories (category_name, description) VALUES (N'Charger & Power', N'Kepala charger, kabel data, dan powerbank');
    IF NOT EXISTS (SELECT 1 FROM dbo.categories WHERE category_name = N'Audio & Wearables')
        INSERT INTO dbo.categories (category_name, description) VALUES (N'Audio & Wearables', N'TWS, earphone, dan smartwatch');
    IF NOT EXISTS (SELECT 1 FROM dbo.categories WHERE category_name = N'Pelindung & Case')
        INSERT INTO dbo.categories (category_name, description) VALUES (N'Pelindung & Case', N'Tempered glass dan hard/soft case');

    DECLARE @CatHP INT = (SELECT category_id FROM dbo.categories WHERE category_name = N'Smartphone');
    DECLARE @CatPower INT = (SELECT category_id FROM dbo.categories WHERE category_name = N'Charger & Power');
    DECLARE @CatAudio INT = (SELECT category_id FROM dbo.categories WHERE category_name = N'Audio & Wearables');
    DECLARE @CatCase INT = (SELECT category_id FROM dbo.categories WHERE category_name = N'Pelindung & Case');

    -- 4.5 Seed Products (initial stock = 0, populated via initial IN stock movement so stock & log stay consistent)
    IF NOT EXISTS (SELECT 1 FROM dbo.products WHERE sku = N'HP-SAM-A15-8128')
        INSERT INTO dbo.products (sku, product_name, brand_id, category_id, spec_summary, cost_price, sell_price, stock_qty, min_stock_qty)
        VALUES (N'HP-SAM-A15-8128', N'Samsung Galaxy A15 8/128GB', @BrandSamsung, @CatHP, N'RAM 8GB, Storage 128GB, AMOLED 90Hz', 1850000, 2199000, 0, 3);

    IF NOT EXISTS (SELECT 1 FROM dbo.products WHERE sku = N'HP-XIA-RN13-8256')
        INSERT INTO dbo.products (sku, product_name, brand_id, category_id, spec_summary, cost_price, sell_price, stock_qty, min_stock_qty)
        VALUES (N'HP-XIA-RN13-8256', N'Redmi Note 13 8/256GB', @BrandXiaomi, @CatHP, N'RAM 8GB, Storage 256GB, AMOLED 120Hz', 2050000, 2399000, 0, 3);

    IF NOT EXISTS (SELECT 1 FROM dbo.products WHERE sku = N'HP-APP-IP13-128')
        INSERT INTO dbo.products (sku, product_name, brand_id, category_id, spec_summary, cost_price, sell_price, stock_qty, min_stock_qty)
        VALUES (N'HP-APP-IP13-128', N'iPhone 13 128GB Midnight', @BrandApple, @CatHP, N'128GB, iOS, Garansi Resmi', 7450000, 8299000, 0, 2);

    IF NOT EXISTS (SELECT 1 FROM dbo.products WHERE sku = N'HP-OPP-A79-8256')
        INSERT INTO dbo.products (sku, product_name, brand_id, category_id, spec_summary, cost_price, sell_price, stock_qty, min_stock_qty)
        VALUES (N'HP-OPP-A79-8256', N'OPPO A79 5G 8/256GB', @BrandOppo, @CatHP, N'RAM 8GB, Storage 256GB, 5G', 2550000, 2999000, 0, 2);

    IF NOT EXISTS (SELECT 1 FROM dbo.products WHERE sku = N'ACC-ANK-PB10K-22W')
        INSERT INTO dbo.products (sku, product_name, brand_id, category_id, spec_summary, cost_price, sell_price, stock_qty, min_stock_qty)
        VALUES (N'ACC-ANK-PB10K-22W', N'Anker PowerCore 10000mAh 22.5W', @BrandAnker, @CatPower, N'10000mAh, USB-C PD 22.5W', 210000, 299000, 0, 5);

    IF NOT EXISTS (SELECT 1 FROM dbo.products WHERE sku = N'ACC-SAM-CHG25W')
        INSERT INTO dbo.products (sku, product_name, brand_id, category_id, spec_summary, cost_price, sell_price, stock_qty, min_stock_qty)
        VALUES (N'ACC-SAM-CHG25W', N'Samsung Travel Adapter 25W Original', @BrandSamsung, @CatPower, N'Super Fast Charging 25W USB-C', 115000, 179000, 0, 5);

    IF NOT EXISTS (SELECT 1 FROM dbo.products WHERE sku = N'ACC-XIA-BUDS5')
        INSERT INTO dbo.products (sku, product_name, brand_id, category_id, spec_summary, cost_price, sell_price, stock_qty, min_stock_qty)
        VALUES (N'ACC-XIA-BUDS5', N'Redmi Buds 5 Wireless Earbuds', @BrandXiaomi, @CatAudio, N'ANC, Bluetooth 5.3, IP54', 265000, 349000, 0, 4);

    IF NOT EXISTS (SELECT 1 FROM dbo.products WHERE sku = N'ACC-TG-UNIV')
        INSERT INTO dbo.products (sku, product_name, brand_id, category_id, spec_summary, cost_price, sell_price, stock_qty, min_stock_qty)
        VALUES (N'ACC-TG-UNIV', N'Tempered Glass Anti-Blue Light', @BrandOppo, @CatCase, N'9H Hardness, Anti-Fingerprint', 15000, 35000, 0, 10);

    -- Helper macro-like initial stock seeding (idempotent via reference_code 'INIT-STOCK-SEED')
    IF NOT EXISTS (SELECT 1 FROM dbo.stock_movements WHERE reference_code = N'INIT-STOCK-SEED')
    BEGIN
        DECLARE @StockSeed TABLE (
            sku         NVARCHAR(40),
            qty_in      INT,
            notes       NVARCHAR(255)
        );

        INSERT INTO @StockSeed (sku, qty_in, notes) VALUES
            (N'HP-SAM-A15-8128',   10, N'Stok awal pembukaan toko'),
            (N'HP-XIA-RN13-8256',   8, N'Stok awal pembukaan toko'),
            (N'HP-APP-IP13-128',    5, N'Stok awal pembukaan toko'),
            (N'HP-OPP-A79-8256',    6, N'Stok awal pembukaan toko'),
            (N'ACC-ANK-PB10K-22W', 15, N'Stok awal pembukaan toko'),
            (N'ACC-SAM-CHG25W',    20, N'Stok awal pembukaan toko'),
            (N'ACC-XIA-BUDS5',     12, N'Stok awal pembukaan toko'),
            (N'ACC-TG-UNIV',       30, N'Stok awal pembukaan toko');

        INSERT INTO dbo.stock_movements (product_id, user_id, movement_type, qty_change, stock_before, stock_after, reference_code, notes)
        SELECT
            p.product_id,
            @UserGudang,
            'IN',
            s.qty_in,
            p.stock_qty,
            p.stock_qty + s.qty_in,
            N'INIT-STOCK-SEED',
            s.notes
        FROM @StockSeed s
        JOIN dbo.products p ON p.sku = s.sku;

        UPDATE p
        SET p.stock_qty = p.stock_qty + s.qty_in,
            p.updated_at = SYSDATETIME()
        FROM dbo.products p
        JOIN @StockSeed s ON p.sku = s.sku;
    END

    -- 4.6 Seed Customers
    IF NOT EXISTS (SELECT 1 FROM dbo.customers WHERE customer_code = N'CUST-0001')
        INSERT INTO dbo.customers (customer_code, full_name, phone, email, address)
        VALUES (N'CUST-0001', N'Dimas Aditya', N'085640112233', N'dimas.aditya@example.com', N'Jl. Lawu No. 14, Karanganyar');

    IF NOT EXISTS (SELECT 1 FROM dbo.customers WHERE customer_code = N'CUST-0002')
        INSERT INTO dbo.customers (customer_code, full_name, phone, email, address)
        VALUES (N'CUST-0002', N'Nadia Kusuma', N'085729445566', N'nadia.kusuma@example.com', N'Jl. Slamet Riyadi No. 88, Surakarta');

    DECLARE @Cust1 INT = (SELECT customer_id FROM dbo.customers WHERE customer_code = N'CUST-0001');
    DECLARE @Cust2 INT = (SELECT customer_id FROM dbo.customers WHERE customer_code = N'CUST-0002');

    -- 4.7 Seed Sample Completed Transaction #1 (INV-20261209-0001) & deduct stock
    IF NOT EXISTS (SELECT 1 FROM dbo.transactions WHERE invoice_no = N'INV-20261209-0001')
    BEGIN
        DECLARE @P1 INT = (SELECT product_id FROM dbo.products WHERE sku = N'HP-SAM-A15-8128');
        DECLARE @P2 INT = (SELECT product_id FROM dbo.products WHERE sku = N'ACC-TG-UNIV');

        DECLARE @Price1 DECIMAL(18,2) = (SELECT sell_price FROM dbo.products WHERE product_id = @P1);
        DECLARE @Price2 DECIMAL(18,2) = (SELECT sell_price FROM dbo.products WHERE product_id = @P2);

        DECLARE @Qty1 INT = 1;
        DECLARE @Qty2 INT = 1;

        DECLARE @Line1 DECIMAL(18,2) = @Qty1 * @Price1;
        DECLARE @Line2 DECIMAL(18,2) = @Qty2 * @Price2;
        DECLARE @Subtotal DECIMAL(18,2) = @Line1 + @Line2;
        DECLARE @Discount DECIMAL(18,2) = 34000;
        DECLARE @GrandTotal DECIMAL(18,2) = @Subtotal - @Discount;
        DECLARE @Paid DECIMAL(18,2) = 2250000;
        DECLARE @Change DECIMAL(18,2) = @Paid - @GrandTotal;

        INSERT INTO dbo.transactions (
            invoice_no, cashier_user_id, customer_id, payment_method,
            subtotal_amount, discount_amount, grand_total, paid_amount, change_amount, status
        )
        VALUES (
            N'INV-20261209-0001', @UserKasir, @Cust1, 'CASH',
            @Subtotal, @Discount, @GrandTotal, @Paid, @Change, 'COMPLETED'
        );

        DECLARE @Tx1 INT = SCOPE_IDENTITY();

        INSERT INTO dbo.transaction_items (transaction_id, product_id, qty, unit_price, discount_per_item, line_total)
        VALUES
            (@Tx1, @P1, @Qty1, @Price1, 0, @Line1),
            (@Tx1, @P2, @Qty2, @Price2, 0, @Line2);

        -- Deduct stock & record movement for P1
        DECLARE @BeforeP1 INT = (SELECT stock_qty FROM dbo.products WHERE product_id = @P1);
        UPDATE dbo.products SET stock_qty = stock_qty - @Qty1, updated_at = SYSDATETIME() WHERE product_id = @P1;
        INSERT INTO dbo.stock_movements (product_id, user_id, movement_type, qty_change, stock_before, stock_after, reference_code, notes)
        VALUES (@P1, @UserKasir, 'OUT', -@Qty1, @BeforeP1, @BeforeP1 - @Qty1, N'INV-20261209-0001', N'Penjualan kasir');

        -- Deduct stock & record movement for P2
        DECLARE @BeforeP2 INT = (SELECT stock_qty FROM dbo.products WHERE product_id = @P2);
        UPDATE dbo.products SET stock_qty = stock_qty - @Qty2, updated_at = SYSDATETIME() WHERE product_id = @P2;
        INSERT INTO dbo.stock_movements (product_id, user_id, movement_type, qty_change, stock_before, stock_after, reference_code, notes)
        VALUES (@P2, @UserKasir, 'OUT', -@Qty2, @BeforeP2, @BeforeP2 - @Qty2, N'INV-20261209-0001', N'Penjualan kasir');
    END

    -- 4.8 Seed Sample Completed Transaction #2 (INV-20261209-0002) & deduct stock
    IF NOT EXISTS (SELECT 1 FROM dbo.transactions WHERE invoice_no = N'INV-20261209-0002')
    BEGIN
        DECLARE @P3 INT = (SELECT product_id FROM dbo.products WHERE sku = N'HP-XIA-RN13-8256');
        DECLARE @P4 INT = (SELECT product_id FROM dbo.products WHERE sku = N'ACC-XIA-BUDS5');

        DECLARE @Price3 DECIMAL(18,2) = (SELECT sell_price FROM dbo.products WHERE product_id = @P3);
        DECLARE @Price4 DECIMAL(18,2) = (SELECT sell_price FROM dbo.products WHERE product_id = @P4);

        DECLARE @Qty3 INT = 1;
        DECLARE @Qty4 INT = 1;

        DECLARE @Line3 DECIMAL(18,2) = @Qty3 * @Price3;
        DECLARE @Line4 DECIMAL(18,2) = @Qty4 * @Price4;
        DECLARE @Subtotal2 DECIMAL(18,2) = @Line3 + @Line4;
        DECLARE @Discount2 DECIMAL(18,2) = 0;
        DECLARE @GrandTotal2 DECIMAL(18,2) = @Subtotal2 - @Discount2;

        INSERT INTO dbo.transactions (
            invoice_no, cashier_user_id, customer_id, payment_method,
            subtotal_amount, discount_amount, grand_total, paid_amount, change_amount, status
        )
        VALUES (
            N'INV-20261209-0002', @UserKasir, @Cust2, 'QRIS',
            @Subtotal2, @Discount2, @GrandTotal2, @GrandTotal2, 0, 'COMPLETED'
        );

        DECLARE @Tx2 INT = SCOPE_IDENTITY();

        INSERT INTO dbo.transaction_items (transaction_id, product_id, qty, unit_price, discount_per_item, line_total)
        VALUES
            (@Tx2, @P3, @Qty3, @Price3, 0, @Line3),
            (@Tx2, @P4, @Qty4, @Price4, 0, @Line4);

        DECLARE @BeforeP3 INT = (SELECT stock_qty FROM dbo.products WHERE product_id = @P3);
        UPDATE dbo.products SET stock_qty = stock_qty - @Qty3, updated_at = SYSDATETIME() WHERE product_id = @P3;
        INSERT INTO dbo.stock_movements (product_id, user_id, movement_type, qty_change, stock_before, stock_after, reference_code, notes)
        VALUES (@P3, @UserKasir, 'OUT', -@Qty3, @BeforeP3, @BeforeP3 - @Qty3, N'INV-20261209-0002', N'Penjualan kasir');

        DECLARE @BeforeP4 INT = (SELECT stock_qty FROM dbo.products WHERE product_id = @P4);
        UPDATE dbo.products SET stock_qty = stock_qty - @Qty4, updated_at = SYSDATETIME() WHERE product_id = @P4;
        INSERT INTO dbo.stock_movements (product_id, user_id, movement_type, qty_change, stock_before, stock_after, reference_code, notes)
        VALUES (@P4, @UserKasir, 'OUT', -@Qty4, @BeforeP4, @BeforeP4 - @Qty4, N'INV-20261209-0002', N'Penjualan kasir');
    END

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO

/* ============================================================================
   MODULE 5: QUICK VERIFICATION QUERIES (LKS READINESS CHECK)
   ============================================================================ */
SELECT
    p.sku,
    p.product_name,
    b.brand_name,
    c.category_name,
    p.sell_price,
    p.stock_qty,
    p.min_stock_qty,
    CASE WHEN p.stock_qty <= p.min_stock_qty THEN N'LOW STOCK' ELSE N'OK' END AS stock_status
FROM dbo.products p
JOIN dbo.brands b ON b.brand_id = p.brand_id
JOIN dbo.categories c ON c.category_id = p.category_id
ORDER BY p.product_id;

SELECT
    t.invoice_no,
    t.transaction_date,
    u.username AS cashier,
    ISNULL(cu.full_name, N'Walk-in') AS customer,
    t.payment_method,
    t.grand_total,
    t.status
FROM dbo.transactions t
JOIN dbo.users u ON u.user_id = t.cashier_user_id
LEFT JOIN dbo.customers cu ON cu.customer_id = t.customer_id
ORDER BY t.transaction_id DESC;
GO
