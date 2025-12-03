# Promotion Engine – Sample Microservice Architecture (C# + React)

This repository contains a sample **Promotion Engine** that demonstrates how to model and apply flexible promotion rules (percentage off, fixed amount, BOGO, etc.) to a shopping cart using a clean architecture with .NET, SQL, and a React frontend.

The goal of this project is to showcase:

- Senior-level C# / .NET backend design
- SQL schema design for a promotions system
- Clean separation of concerns (API / Domain / Infrastructure)
- Real-world promotion rule evaluation logic
- A simple React UI that interacts with the API

---

## 🧱 High-Level Architecture

- **React Frontend**
  - Cart page: add/remove items, apply promo code, see live totals
  - Admin page: create and manage promotions

- **.NET Web API (`PromotionEngine.Api`)**
  - `/api/cart` – cart endpoints (add items, update, apply promo)
  - `/api/promotions` – promotion CRUD + evaluation

- **Domain Layer (`PromotionEngine.Domain`)**
  - Core entities: `Product`, `Promotion`, `Cart`, `CartItem`
  - `PromotionEngineService` – evaluates a promotion against a cart
  - Repository interfaces

- **Infrastructure Layer (`PromotionEngine.Infrastructure`)**
  - EF Core DbContext
  - SQL Server database integration
  - Repository implementations

- **Database (SQL Server / Azure SQL)**
  - `Products`, `Promotions`, `PromotionTypes`, `PromotionUsage`

Optionally, this architecture can be extended with:

- Message bus (Service Bus / RabbitMQ / SQS) for `PromotionUpdated` events
- Caching layer for promotion rules

---

## 🗄 Database Schema (Promotions)

Key tables (simplified):

- `Products`
  - Basic product catalog (SKU, name, unit price)

- `PromotionTypes`
  - Lookup for promotion type: `PERCENTAGE`, `FIXED`, `BOGO`, `FREESHIP`

- `Promotions`
  - Core promotions table:
    - `Code`, `Name`, `Description`
    - `PromotionTypeId`
    - `DiscountPercent`, `DiscountAmount`
    - `BuyQuantity`, `GetQuantity`
    - `MinCartTotal`, `MinItemCount`
    - `AppliesToAllProducts`, `AppliesToProductId`
    - `StartDateUtc`, `EndDateUtc`
    - `MaxRedemptions`, `PerCustomerLimit`
    - `IsActive`

- `PromotionUsage`
  - Tracks redemptions by promotion and user/cart/order

See [`sql/01_promotions_schema.sql`](sql/01_promotions_schema.sql) for details.

---

## 🔌 API Endpoints (Overview)

### Cart

- `GET /api/cart`
  - Get the current cart (items, subtotal, discount, total)

- `POST /api/cart/items`
  - Add an item to the cart

- `PUT /api/cart/items/{cartItemId}`
  - Update item quantity

- `DELETE /api/cart/items/{cartItemId}`
  - Remove item from cart

- `POST /api/cart/apply-promo`
  - Apply a promo code to the current cart and recalculate totals

### Promotions

- `GET /api/promotions`
- `GET /api/promotions/{id}`
- `POST /api/promotions`
- `PUT /api/promotions/{id}`
- `DELETE /api/promotions/{id}`
- `POST /api/promotions/evaluate`
  - Evaluate a promotion against a provided cart payload (useful for testing)

---

## 📁 Project Structure

```text
src/
  PromotionEngine.Api/            # Web API endpoints
  PromotionEngine.Domain/         # Entities, interfaces, PromotionEngineService
  PromotionEngine.Infrastructure/ # EF Core, repositories, migrations
  PromotionEngine.Application/    # (optional) application services/use-cases
  PromotionEngine.Shared/         # shared types/helpers

tests/
  PromotionEngine.Domain.Tests/
  PromotionEngine.Api.Tests/
  PromotionEngine.Infrastructure.Tests/

sql/
  01_promotions_schema.sql
