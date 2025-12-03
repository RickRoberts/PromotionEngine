1. High-Level Architecture Overview

Core idea:

React Frontend – cart UI + promo admin UI

API Gateway / Web API – entry point for all HTTP calls

Cart Service – holds cart items, calls Promotion Engine

Promotion Service – CRUD for promotions + exposes EvaluatePromotion

Rule Engine – core logic: percentage off, BOGO, etc.

SQL Database – products, promotions, promo usage, carts

Message Bus (optional “pro” feature”) – publish PromotionUpdated events for caching / analytics

Auth – simple JWT-based auth or Azure AD B2C / Cognito simulation

Think of it as: Cart → Promotion Engine → DB, with a nice React UI in front.

2. Mermaid Architecture Diagram
flowchart LR
    %% Users
    U[User\n(Browser)] -->|HTTPS| FE[React Frontend\n(cart + admin)]

    %% Frontend to API
    FE -->|REST/JSON| APIGW[API Layer\n/.NET Web API]

    %% API layer routing
    APIGW -->|/cart/*| CART[Cart Service\n(.NET)]
    APIGW -->|/promotions/*| PROMO[Promotion Service\n(.NET)]
    APIGW -->|/auth/*| AUTH[Auth Service\n(JWT/OIDC)]

    %% Cart -> Promotion evaluation
    CART -->|EvaluatePromotion(code, cart)| ENGINE[Promotion Engine\n(Rule Evaluator)]
    ENGINE -->|Read rules| PROMODB[(SQL Database\nPromotions, Rules)]
    CART -->|Read products/prices| PRODUCTDB[(SQL Database\nProducts, Prices)]

    %% Promotion management
    PROMO -->|CRUD Promotions| PROMODB
    PROMO -->|Publish PromotionUpdated| BUS[(Message Bus\n(Service Bus / SQS / RabbitMQ))]

    %% Optional consumers (for future expansion)
    BUS --> CACHE[Cache Invalidator\n(Redis, etc.)]
    BUS --> ANALYTICS[Analytics Service\n(Reports, stats)]

    %% Auth
    AUTH -->|Validate user| APIGW


You can tweak labels like Service Bus / SQS depending on whether you want Azure or AWS flavor in the portfolio.

3. Components & Responsibilities (Short and Sharp)
🔹 React Frontend

Cart page: add/remove items, enter promo code, see discount in real time

Checkout summary: show applied promotion details (“30% off”, “Buy 2 Get 1”)

Admin page: manage promotion definitions (name, code, type, dates, conditions)

🔹 API Layer (.NET Web API)

Single entry point for frontend

Routes requests to internal services:

/api/cart/* → Cart Service

/api/promotions/* → Promotion Service

/api/auth/* → Auth Service

🔹 Cart Service

Stores cart state (session-based or user-based)

Calculates totals:

Subtotal

Discount (by calling Promotion Engine)

Final total

Calls Promotion Engine with:

Cart items

Promo code

User context (if needed)

🔹 Promotion Service

Admin CRUD for promotions:

Code: SAVE30, B2G1, etc.

Type: Percentage, Fixed, BOGO, FreeShipping

Conditions: min amount, min quantity, valid dates, applicable SKUs, etc.

Stores rules in Promotions tables in SQL

Emits PromotionUpdated events to message bus (optional advanced feature)

🔹 Promotion Engine (Rule Evaluator)

Real “brain” of the system

Pure business logic: given cart + promotion → returns:

IsValid (bool)

DiscountAmount

AppliedItems / explanation

Reads rules from DB (or from cache in advanced version)

Can be implemented as:

Separate service

Or a “domain” layer inside Promotion Service

🔹 SQL Database

Minimum tables:

Products (Id, Name, Price, Category…)

Promotions (Id, Code, Type, StartDate, EndDate, IsActive…)

PromotionRules (PromotionId, MinCartTotal, MinItemCount, BuyQty, GetQty, DiscountPercent, DiscountAmount…)

Carts + CartItems (optional for persistence)

PromotionUsage (for tracking redemptions)

🔹 Message Bus (Optional “Pro” Layer)

When a promotion is updated:

Publish PromotionUpdated event

Consumers:

Cache Invalidator: drops cached rules

Analytics Service: tracks promo performance for dashboards

This is a nice way to show you understand event-driven architecture.