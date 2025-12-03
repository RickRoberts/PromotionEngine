-- Products table (simplified for demo)
CREATE TABLE dbo.Products (
    ProductId        INT IDENTITY(1,1) PRIMARY KEY,
    Sku              NVARCHAR(50)  NOT NULL UNIQUE,
    Name             NVARCHAR(200) NOT NULL,
    Description      NVARCHAR(1000) NULL,
    UnitPrice        DECIMAL(18,2) NOT NULL,
    IsActive         BIT NOT NULL DEFAULT (1),
    CreatedAtUtc     DATETIME2(0) NOT NULL DEFAULT (SYSUTCDATETIME()),
    UpdatedAtUtc     DATETIME2(0) NULL
);

-- Promotion types (optional lookup)
CREATE TABLE dbo.PromotionTypes (
    PromotionTypeId  INT IDENTITY(1,1) PRIMARY KEY,
    Code             NVARCHAR(50) NOT NULL UNIQUE, -- e.g. PERCENTAGE, FIXED, BOGO, FREESHIP
    Description      NVARCHAR(200) NOT NULL
);

INSERT INTO dbo.PromotionTypes (Code, Description)
VALUES
 ('PERCENTAGE', 'Percentage discount'),
 ('FIXED',      'Fixed amount discount'),
 ('BOGO',       'Buy X Get Y Free'),
 ('FREESHIP',   'Free shipping');

-- Core Promotions table
CREATE TABLE dbo.Promotions (
    PromotionId          INT IDENTITY(1,1) PRIMARY KEY,
    Code                 NVARCHAR(50)  NOT NULL UNIQUE,  -- e.g. SAVE30, B2G1
    Name                 NVARCHAR(200) NOT NULL,
    Description          NVARCHAR(1000) NULL,

    PromotionTypeId      INT NOT NULL FOREIGN KEY REFERENCES dbo.PromotionTypes(PromotionTypeId),

    -- Discount values (interpret based on type)
    DiscountPercent      DECIMAL(5,2)  NULL,  -- e.g. 30.00 = 30%
    DiscountAmount       DECIMAL(18,2) NULL,  -- e.g. 10.00 = $10 off

    -- BOGO / quantity-based
    BuyQuantity          INT NULL,           -- X in "Buy X"
    GetQuantity          INT NULL,           -- Y in "Get Y Free"

    -- Eligibility / conditions
    MinCartTotal         DECIMAL(18,2) NULL, -- minimum cart subtotal
    MinItemCount         INT NULL,           -- minimum total quantity in cart

    -- Scope of promotion
    AppliesToAllProducts BIT NOT NULL DEFAULT (1),
    AppliesToProductId   INT NULL FOREIGN KEY REFERENCES dbo.Products(ProductId),

    -- Validity window
    StartDateUtc         DATETIME2(0) NOT NULL,
    EndDateUtc           DATETIME2(0) NOT NULL,

    -- Limits
    MaxRedemptions       INT NULL,           -- total uses system-wide
    PerCustomerLimit     INT NULL,           -- per user/customer

    IsActive             BIT NOT NULL DEFAULT (1),
    CreatedAtUtc         DATETIME2(0) NOT NULL DEFAULT (SYSUTCDATETIME()),
    UpdatedAtUtc         DATETIME2(0) NULL
);

-- Track usage of promotions (optional but nice)
CREATE TABLE dbo.PromotionUsage (
    PromotionUsageId INT IDENTITY(1,1) PRIMARY KEY,
    PromotionId      INT NOT NULL FOREIGN KEY REFERENCES dbo.Promotions(PromotionId),
    UserId           NVARCHAR(100) NULL,       -- or CustomerId if you model customers
    CartId           UNIQUEIDENTIFIER NULL,    -- if you persist carts
    OrderId          NVARCHAR(50) NULL,        -- or INT if you have orders
    UsedAtUtc        DATETIME2(0) NOT NULL DEFAULT (SYSUTCDATETIME())
);

-- Helpful index for evaluating eligibility by code and date
CREATE INDEX IX_Promotions_Code_Active_Date
ON dbo.Promotions (Code, IsActive, StartDateUtc, EndDateUtc);
