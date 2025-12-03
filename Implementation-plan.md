# Promotion Engine & Cart Implementation Plan

**Project Name:** Promotion Engine Demo  
**Tech Stack:**  
- Backend: .NET 8, ASP.NET Core Web API  
- Domain: C# (Clean Architecture style)  
- Data: SQL Server (local or Azure SQL)  
- Frontend: React + TypeScript (Vite or CRA)  
- Optional: Docker (for DB + API), Azure App Service / Azure SQL for hosting

---

## 1. Goals & Scope

### 1.1 Primary Goals

- Implement a **Promotion Engine** that can evaluate promotions such as:
  - Percentage discount (e.g., 30% off)
  - Fixed amount discount (e.g., $10 off)
  - Buy X Get Y Free (BOGO)
  - Free shipping (optional logic)
- Implement a **Cart Service** that:
  - Manages cart items (add/update/remove)
  - Calls the Promotion Engine to apply a promo code
  - Returns updated totals to the frontend
- Build a **React UI** that:
  - Displays cart items and totals
  - Allows entering a promo code and seeing the discount applied
  - Has a simple admin view to create/manage promotions

### 1.2 Secondary Goals

- Show clean architecture practices (Domain / Infrastructure / API separation).
- Demonstrate good API design, DTO usage, and validation.
- Include unit tests around the **PromotionEngineService**.
- Provide a structure that can be easily extended (more promotion types, caching, message bus).

---

## 2. High-Level Architecture

- **React Frontend**
  - Cart page (list items, totals, promo input)
  - Basic admin page to manage promotions

- **API Layer (`PromotionEngine.Api`)**
  - `/api/cart` endpoints for cart operations and applying promotions
  - `/api/promotions` endpoints for CRUD and evaluation

- **Domain Layer (`PromotionEngine.Domain`)**
  - Entities: `Product`, `Promotion`, `PromotionType`, `Cart`, `CartItem`, `PromotionRule` (if needed)
  - Interfaces: `IPromotionRepository`, `IProductRepository`, `ICartRepository`, `IPromotionEngine`
  - Service: `PromotionEngineService` (core rule evaluation)

- **Infrastructure Layer (`PromotionEngine.Infrastructure`)**
  - EF Core DbContext + mappings
  - Repository implementations
  - SQL Server integration

- **Database**
  - Tables: `Products`, `PromotionTypes`, `Promotions`, `PromotionUsage` (and optional `Carts` / `CartItems`)

---

## 3. Project Structure

Create a solution `PromotionEngine.sln` with projects:

```text
promotion-engine/
├─ src/
│  ├─ PromotionEngine.Api/
│  ├─ PromotionEngine.Domain/
│  ├─ PromotionEngine.Infrastructure/
│  ├─ PromotionEngine.Application/   # optional for use-cases
│  └─ PromotionEngine.Shared/        # common types/helpers (optional)
├─ tests/
│  ├─ PromotionEngine.Domain.Tests/
│  ├─ PromotionEngine.Api.Tests/
│  └─ PromotionEngine.Infrastructure.Tests/
└─ sql/
   └─ 01_promotions_schema.sql

3.1 Namespaces

PromotionEngine.Api

PromotionEngine.Domain

PromotionEngine.Infrastructure

PromotionEngine.Application

PromotionEngine.Shared

4. Database Schema (Promotions)

Create sql/01_promotions_schema.sql with:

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

CREATE TABLE dbo.PromotionTypes (
    PromotionTypeId  INT IDENTITY(1,1) PRIMARY KEY,
    Code             NVARCHAR(50) NOT NULL UNIQUE, -- PERCENTAGE, FIXED, BOGO, FREESHIP
    Description      NVARCHAR(200) NOT NULL
);

INSERT INTO dbo.PromotionTypes (Code, Description)
VALUES
 ('PERCENTAGE', 'Percentage discount'),
 ('FIXED',      'Fixed amount discount'),
 ('BOGO',       'Buy X Get Y Free'),
 ('FREESHIP',   'Free shipping');

CREATE TABLE dbo.Promotions (
    PromotionId          INT IDENTITY(1,1) PRIMARY KEY,
    Code                 NVARCHAR(50)  NOT NULL UNIQUE,
    Name                 NVARCHAR(200) NOT NULL,
    Description          NVARCHAR(1000) NULL,
    PromotionTypeId      INT NOT NULL FOREIGN KEY REFERENCES dbo.PromotionTypes(PromotionTypeId),
    DiscountPercent      DECIMAL(5,2)  NULL,
    DiscountAmount       DECIMAL(18,2) NULL,
    BuyQuantity          INT NULL,
    GetQuantity          INT NULL,
    MinCartTotal         DECIMAL(18,2) NULL,
    MinItemCount         INT NULL,
    AppliesToAllProducts BIT NOT NULL DEFAULT (1),
    AppliesToProductId   INT NULL FOREIGN KEY REFERENCES dbo.Products(ProductId),
    StartDateUtc         DATETIME2(0) NOT NULL,
    EndDateUtc           DATETIME2(0) NOT NULL,
    MaxRedemptions       INT NULL,
    PerCustomerLimit     INT NULL,
    IsActive             BIT NOT NULL DEFAULT (1),
    CreatedAtUtc         DATETIME2(0) NOT NULL DEFAULT (SYSUTCDATETIME()),
    UpdatedAtUtc         DATETIME2(0) NULL
);

CREATE TABLE dbo.PromotionUsage (
    PromotionUsageId INT IDENTITY(1,1) PRIMARY KEY,
    PromotionId      INT NOT NULL FOREIGN KEY REFERENCES dbo.Promotions(PromotionId),
    UserId           NVARCHAR(100) NULL,
    CartId           UNIQUEIDENTIFIER NULL,
    OrderId          NVARCHAR(50) NULL,
    UsedAtUtc        DATETIME2(0) NOT NULL DEFAULT (SYSUTCDATETIME())
);

CREATE INDEX IX_Promotions_Code_Active_Date
ON dbo.Promotions (Code, IsActive, StartDateUtc, EndDateUtc);


Optional:

Add Carts and CartItems tables if you want persistence beyond in-memory.

5. Domain Design
5.1 Entities

In PromotionEngine.Domain/Entities:

Product

Promotion

PromotionType

Cart

CartItem

5.2 Enum

PromotionTypeEnum corresponding to:

PERCENTAGE

FIXED

BOGO

FREESHIP

5.3 Interfaces

In PromotionEngine.Domain/Interfaces:

IPromotionRepository

Task<Promotion?> GetByCodeAsync(string code, DateTime utcNow);

Task<IEnumerable<Promotion>> GetAllAsync();

Task AddAsync(Promotion promotion);

Task UpdateAsync(Promotion promotion);

IProductRepository

ICartRepository

IPromotionEngine

PromotionEvaluationResult Evaluate(Promotion promotion, Cart cart);

5.4 PromotionEngineService

In PromotionEngine.Domain/Services/PromotionEngineService.cs:

Implements IPromotionEngine

Given Promotion + Cart, decides:

IsValid

DiscountAmount

NewTotal

Explanation / applied lines

Implement rule branches based on PromotionTypeEnum.

6. Infrastructure Layer
6.1 DbContext

PromotionEngine.Infrastructure/Data/PromotionEngineDbContext.cs:

DbSets:

DbSet<Product>

DbSet<Promotion>

DbSet<PromotionType>

DbSet<PromotionUsage>

Fluent configuration mapping to the SQL schema.

6.2 Repositories

Implement:

PromotionRepository (IPromotionRepository)

ProductRepository

CartRepository (in-memory or DB-based)

Use EF Core for data access.

6.3 Dependency Injection Helper

PromotionEngine.Infrastructure/DependencyInjection.cs:

Extension method: AddInfrastructure(IServiceCollection services, IConfiguration config)

Configure DbContext

Register repositories

7. API Design
7.1 DTOs

In PromotionEngine.Api/Models:

Cart DTOs:

CartDto

CartItemDto

AddCartItemRequest

UpdateCartItemRequest

ApplyPromoRequest

Promotion DTOs:

PromotionDto

CreatePromotionRequest

UpdatePromotionRequest

EvaluatePromotionRequest

EvaluatePromotionResponse

7.2 Cart API Endpoints

CartController:

GET /api/cart

Returns current cart (hardcode a user/session ID for now).

POST /api/cart/items

Add an item to the cart.

PUT /api/cart/items/{cartItemId}

Update quantity.

DELETE /api/cart/items/{cartItemId}

Remove item.

POST /api/cart/apply-promo

Body: ApplyPromoRequest { string PromoCode }

Steps:

Load cart.

Fetch promotion by code.

Call IPromotionEngine.Evaluate.

Return updated cart with discount info.

7.3 Promotions API Endpoints

PromotionsController:

GET /api/promotions

List promotions (with optional filters).

GET /api/promotions/{id}

Get a single promotion.

POST /api/promotions

Create a promotion.

PUT /api/promotions/{id}

Update existing promotion.

DELETE /api/promotions/{id}

Soft delete or mark inactive.

POST /api/promotions/evaluate

Body: EvaluatePromotionRequest { string PromoCode; CartDto Cart; }

Returns evaluation result only (no persistence).

8. Backend Implementation Steps (Cursor-Friendly Order)

Create solution and projects

dotnet new sln

dotnet new webapi -n PromotionEngine.Api

dotnet new classlib -n PromotionEngine.Domain

dotnet new classlib -n PromotionEngine.Infrastructure

(Optional) dotnet new classlib -n PromotionEngine.Application

Add them to the solution and set project references:

Api → Domain, Infrastructure

Infrastructure → Domain

Implement Domain entities & interfaces

Product, Promotion, Cart, CartItem

PromotionTypeEnum

IPromotionRepository, IPromotionEngine, etc.

Implement PromotionEngineService

Handle PERCENTAGE, FIXED, BOGO logic.

Return a PromotionEvaluationResult object.

Create DbContext & EF Core configuration

Map domain entities to schema.

Configure connection string in appsettings.json.

Implement repositories

PromotionRepository, ProductRepository, CartRepository (simple implementation).

Wire up Dependency Injection

In Program.cs, register DbContext, repositories, and IPromotionEngine.

Implement CartController

In-memory cart or persisted.

Include apply-promo endpoint that calls IPromotionEngine.

Implement PromotionsController

CRUD + evaluate endpoint.

Add unit tests in PromotionEngine.Domain.Tests

Test PromotionEngineService:

percentage discount

fixed discount

BOGO

min cart total conditions

Run & verify with Swagger

dotnet run and test endpoints with Swagger UI.

9. Frontend (React) Implementation Plan

Create a client/ folder with React + TypeScript.

Initialize React app

npm create vite@latest client -- --template react-ts

Or npx create-react-app client --template typescript

Pages/Components

CartPage

Shows list of products in cart.

Subtotal, discount, total.

Form input for promo code + "Apply".

AdminPromotionsPage

List promotions (call GET /api/promotions).

Simple form to add/edit promotions.

API Client

Use Axios or fetch.

api/cart.ts for cart endpoints.

api/promotions.ts for promotion endpoints.

State Management

Local state or simple context for cart.

Cart load on page mount (GET /api/cart).

Apply Promo Flow

User enters code.

Frontend calls POST /api/cart/apply-promo.

Update cart state with returned totals.

10. Optional Enhancements

Add authentication (JWT or dummy user).

Add logging & error handling middleware.

Add caching for promotions (in-memory or Redis).

Add a separate PromotionEngine.gRPC service.

Add Docker support:

docker-compose with SQL Server + API + client.

11. Deliverables

Fully working Web API:

Cart & Promotions controllers

PromotionEngineService with unit tests

SQL schema script(s) under sql/

React frontend that interacts with the API

README.md describing architecture, setup, and usage