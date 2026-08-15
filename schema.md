# 🗄️ SCHEMA.md — Database Design for Dawaey (NutriSafe)

> **This document describes the complete data architecture of the application.**
> It covers Firestore collections, Hive local boxes, and data model relationships.

---

## 🔥 Firebase Firestore Schema

### Collection: `users`
> المستخدمون المسجلون في التطبيق

| Field       | Type        | Description                    | Required |
|-------------|-------------|--------------------------------|----------|
| `uid`       | `string`    | Firebase Auth UID (Document ID)| ✅       |
| `name`      | `string`    | اسم المستخدم                   | ✅       |
| `email`     | `string`    | البريد الإلكتروني               | ✅       |
| `phone`     | `string?`   | رقم الهاتف                     | ❌       |
| `photoUrl`  | `string?`   | رابط صورة الملف الشخصي          | ❌       |
| `createdAt` | `timestamp` | تاريخ إنشاء الحساب              | ✅       |

**Sub-collections under each user:**

#### `users/{uid}/favorites`
> وصفات المفضلة لكل مستخدم

| Field          | Type       | Description          |
|----------------|------------|----------------------|
| `id`           | `string`   | Recipe ID (Doc ID)   |
| `title`        | `string`   | عنوان الوصفة         |
| `imageUrl`     | `string`   | رابط الصورة           |
| `calories`     | `int`      | السعرات الحرارية      |
| `prepTime`     | `int`      | وقت التحضير (دقائق)   |
| `category`     | `string`   | التصنيف               |
| `advice`       | `string?`  | نصيحة غذائية          |
| `ingredients`  | `List<string>` | المكونات          |
| `instructions` | `List<string>` | طريقة التحضير     |

#### `users/{uid}/symptoms`
> سجل الأعراض الصحية

| Field       | Type            | Description                         |
|-------------|-----------------|-------------------------------------|
| `id`        | `string`        | Auto-generated Doc ID               |
| `note`      | `string`        | ملاحظات إضافية                       |
| `severity`  | `string`        | شدة العرض: `بسيطة` / `متوسطة` / `شديدة` |
| `symptoms`  | `List<string>`  | قائمة الأعراض (انتفاخ، ألم، إسهال...) |
| `timestamp` | `timestamp`     | وقت تسجيل العرض                      |

#### `users/{uid}/meals`
> مفكرة الطعام اليومية

| Field         | Type        | Description                               |
|---------------|-------------|-------------------------------------------|
| `id`          | `string`    | Auto-generated Doc ID                     |
| `name`        | `string`    | نوع الوجبة (فطور، غداء، عشاء، سناك)        |
| `description` | `string`    | وصف الأكل المتناول                         |
| `imageUrl`    | `string?`   | صورة الوجبة (اختياري)                       |
| `mood`        | `string`    | الشعور بعد الأكل: `سعيد` / `تعب` / `neutral` |
| `timestamp`   | `timestamp` | وقت تسجيل الوجبة                           |

#### `users/{uid}/water_logs`
> سجل شرب الماء اليومي

| Field       | Type        | Description           |
|-------------|-------------|-----------------------|
| `amount`    | `int`       | كمية الماء بالمل       |
| `timestamp` | `timestamp` | وقت التسجيل (Server)  |

#### `users/{uid}/calorie_logs`
> سجل السعرات الحرارية اليومي

| Field       | Type        | Description           |
|-------------|-------------|-----------------------|
| `amount`    | `int`       | السعرات المستهلكة      |
| `timestamp` | `timestamp` | وقت التسجيل (Server)  |

#### `users/{uid}/notifications`
> إشعارات المستخدم

| Field       | Type        | Description                                    |
|-------------|-------------|------------------------------------------------|
| `id`        | `string`    | Document ID                                    |
| `title`     | `string`    | عنوان الإشعار                                   |
| `body`      | `string`    | محتوى الإشعار                                   |
| `timestamp` | `timestamp` | وقت الإشعار                                     |
| `isRead`    | `bool`      | هل تم قراءته؟ (default: `false`)                |
| `type`      | `string?`   | نوع الإشعار: `system` / `achievement` / `reminder` |
| `linkUrl`   | `string?`   | رابط مرتبط (اختياري)                             |

#### `users/{uid}/addresses`
> عناوين التوصيل

| Field       | Type      | Description           |
|-------------|-----------|----------------------|
| `id`        | `string`  | Document ID          |
| `city`      | `string`  | المدينة               |
| `street`    | `string`  | الشارع والعنوان       |
| `phone`     | `string`  | رقم الهاتف للتوصيل    |
| `isDefault` | `bool`    | عنوان افتراضي؟        |

#### `users/{uid}/orders`
> طلبات المستخدم (نسخة شخصية)

| Field             | Type                      | Description                                          |
|-------------------|---------------------------|------------------------------------------------------|
| `id`              | `string`                  | Document ID                                          |
| `userId`          | `string`                  | UID المستخدم                                          |
| `items`           | `List<Map<string, dynamic>>` | المنتجات المطلوبة (name, price, quantity, imageUrl) |
| `totalAmount`     | `double`                  | المبلغ الإجمالي                                       |
| `shippingAddress` | `Map?`                    | عنوان التوصيل                                         |
| `paymentMethod`   | `string`                  | طريقة الدفع (default: `كاش`)                          |
| `status`          | `string`                  | `pending` / `processing` / `shipped` / `delivered` / `cancelled` |
| `timestamp`       | `timestamp`               | وقت الطلب                                             |

#### `users/{uid}/cart`
> سلة التسوق السحابية

| Field   | Type                          | Description       |
|---------|-------------------------------|-------------------|
| `items` | `List<Map<string, dynamic>>`  | عناصر السلة الحالية |

> **Note:** Document ID is always `current_cart`

---

### Collection: `health_profiles`
> الملفات الصحية للمستخدمين

| Field                 | Type                          | Description                             |
|-----------------------|-------------------------------|-----------------------------------------|
| `condition`           | `string`                      | الحالة الطبية الرئيسية                    |
| `otherCondition`      | `string`                      | حالة أخرى (إذا اختار "أخرى")              |
| `symptoms`            | `List<string>`                | الأعراض الرئيسية                          |
| `severity`            | `string`                      | شدة الحالة: `بسيطة` / `متوسطة` / `شديدة` |
| `triggers`            | `List<string>`                | المحفزات الغذائية                         |
| `medications`         | `string`                      | الأدوية الحالية                           |
| `medicationSchedules` | `List<Map<string, dynamic>>`  | جداول الأدوية (name, time, dose)         |
| `discoveryDate`       | `string`                      | تاريخ اكتشاف المرض                       |
| `hasFamilyHistory`    | `bool`                        | هل يوجد تاريخ عائلي؟                     |
| `targetCalories`      | `int`                         | هدف السعرات اليومي (محسوب BMR)           |
| `targetWater`         | `int`                         | هدف الماء اليومي (weight × 35 ml)        |
| `weight`              | `double`                      | الوزن (كجم)                              |
| `height`              | `double`                      | الطول (سم)                               |
| `targetWeight`        | `double`                      | الوزن المستهدف                            |
| `goal`                | `string`                      | الهدف: `إنقاص الوزن` / `زيادة الوزن` / `الحفاظ على الوزن` |
| `age`                 | `int`                         | العمر                                    |
| `gender`              | `string`                      | الجنس: `ذكر` / `أنثى`                    |
| `points`              | `int`                         | النقاط المكتسبة                           |
| `level`               | `int`                         | المستوى الحالي                            |
| `xp`                  | `int`                         | نقاط الخبرة                              |

> **Document ID** = User's Firebase UID

---

### Collection: `products`
> المنتجات الصحية في المتاجر

| Field         | Type      | Description                          |
|---------------|-----------|--------------------------------------|
| `id`          | `string`  | Document ID                          |
| `name`        | `string`  | اسم المنتج                           |
| `description` | `string`  | الوصف والمكونات                       |
| `price`       | `double`  | السعر                                 |
| `imageUrl`    | `string`  | رابط صورة المنتج                      |
| `storeName`   | `string`  | اسم المتجر (غدائك دوائك، فيردي...)    |
| `category`    | `string`  | التصنيف (خالي من الجلوتين، عضوي...)    |

**Sub-collection:** `products/{id}/reviews`

---

### Collection: `recipes`
> الوصفات الصحية (أكلات ليبية + دولية)

| Field          | Type            | Description                                 |
|----------------|-----------------|---------------------------------------------|
| `id`           | `string`        | Document ID                                 |
| `title`        | `string`        | عنوان الوصفة                                 |
| `imageUrl`     | `string`        | رابط الصورة                                  |
| `calories`     | `int`           | السعرات الحرارية                              |
| `prepTime`     | `int`           | وقت التحضير (دقائق)                          |
| `ingredients`  | `List<string>`  | المكونات                                     |
| `instructions` | `List<string>`  | خطوات التحضير                                |
| `category`     | `string`        | التصنيف: `ليبية` / `عالمية` / `سناك` / `عام` |
| `suitableFor`  | `List<string>`  | مناسب لـ: `gluten_free`, `lactose_free`...   |
| `advice`       | `string?`       | نصيحة غذائية                                 |
| `sourceUrl`    | `string?`       | رابط المصدر الأصلي                            |

**Sub-collection:** `recipes/{id}/reviews`

---

### Collection: `orders`
> الطلبات العامة (نسخة الإدارة)

> Same schema as `users/{uid}/orders` — يتم حفظ نسخة هنا للإدارة دائماً.

---

### Sub-collection: `*/reviews`
> التقييمات (مشتركة بين products و recipes)

| Field        | Type        | Description                    |
|-------------|-------------|--------------------------------|
| `id`        | `string`    | Document ID                    |
| `userId`    | `string`    | UID المُقيّم                    |
| `userName`  | `string`    | اسم المُقيّم                    |
| `userImage` | `string?`   | صورة المُقيّم                   |
| `rating`    | `double`    | التقييم (1-5 نجوم)              |
| `comment`   | `string`    | التعليق                         |
| `timestamp` | `timestamp` | وقت التقييم                     |
| `targetId`  | `string`    | ID المنتج أو الوصفة             |
| `targetType`| `string`    | `product` أو `recipe`          |

---

## 📦 Hive Local Storage Schema

### Box: `settings`
> الإعدادات العامة للتطبيق

| Key              | Type     | Description              |
|------------------|----------|--------------------------|
| `theme_mode`     | `string` | `light` / `dark` / `system` |
| `font_scale`     | `double` | حجم الخط (1.0 default)    |
| `locale`         | `string` | `ar` / `en`               |

### Box: `health_profile`
> الملف الصحي (Offline Cache)

| Key                | Type     | Description                |
|--------------------|----------|----------------------------|
| `{uid}_profile`    | `Map`    | نسخة كاملة من health_profiles |
| `pending_tasks`    | `List`   | مهام معلقة للمزامنة مع Firebase |

### Box: `symptoms`
> سجل الأعراض (Offline Cache)

| Key          | Type   | Description              |
|-------------|--------|--------------------------|
| `{uid}_log` | `List` | قائمة الأعراض المسجلة     |

### Box: `meals`
> مفكرة الطعام (Offline Cache)

| Key          | Type   | Description            |
|-------------|--------|------------------------|
| `{uid}_log` | `List` | قائمة الوجبات المسجلة   |

---

## 🔗 Entity Relationships Diagram (ERD)

```mermaid
erDiagram
    USER ||--o{ SYMPTOM : "logs"
    USER ||--o{ MEAL : "tracks"
    USER ||--o{ FAVORITE : "saves"
    USER ||--o{ NOTIFICATION : "receives"
    USER ||--o{ ORDER : "places"
    USER ||--o{ ADDRESS : "has"
    USER ||--|| HEALTH_PROFILE : "has one"
    USER ||--o| CART : "has current"
    USER ||--o{ WATER_LOG : "logs"
    USER ||--o{ CALORIE_LOG : "logs"

    PRODUCT ||--o{ REVIEW : "has"
    RECIPE ||--o{ REVIEW : "has"
    
    ORDER }o--|| ADDRESS : "ships to"
    ORDER }o--o{ PRODUCT : "contains"

    USER {
        string uid PK
        string name
        string email
        string phone
        string photoUrl
        timestamp createdAt
    }

    HEALTH_PROFILE {
        string uid PK "FK to USER"
        string condition
        string severity
        list symptoms
        list triggers
        string medications
        list medicationSchedules
        double weight
        double height
        int targetCalories
        int targetWater
        int points
        int level
        int xp
    }

    PRODUCT {
        string id PK
        string name
        string description
        double price
        string imageUrl
        string storeName
        string category
    }

    RECIPE {
        string id PK
        string title
        string imageUrl
        int calories
        int prepTime
        list ingredients
        list instructions
        string category
        list suitableFor
    }

    SYMPTOM {
        string id PK
        string note
        string severity
        list symptoms
        timestamp timestamp
    }

    MEAL {
        string id PK
        string name
        string description
        string imageUrl
        string mood
        timestamp timestamp
    }

    ORDER {
        string id PK
        string userId FK
        list items
        double totalAmount
        string paymentMethod
        string status
        timestamp timestamp
    }

    REVIEW {
        string id PK
        string userId FK
        string userName
        double rating
        string comment
        string targetId FK
        string targetType
        timestamp timestamp
    }

    NOTIFICATION {
        string id PK
        string title
        string body
        string type
        bool isRead
        timestamp timestamp
    }

    ADDRESS {
        string id PK
        string city
        string street
        string phone
        bool isDefault
    }

    FAVORITE {
        string id PK "Recipe ID"
        string title
        int calories
    }

    WATER_LOG {
        int amount
        timestamp timestamp
    }

    CALORIE_LOG {
        int amount
        timestamp timestamp
    }

    CART {
        list items
    }
```

---

## 🔄 Data Sync Strategy

```
┌─────────────┐     ┌──────────┐     ┌───────────────┐
│   UI Layer   │────▶│   Hive   │────▶│   Firestore   │
│  (Screens)   │     │ (Local)  │     │   (Cloud)     │
└─────────────┘     └──────────┘     └───────────────┘
       │                  │                    │
       │   Offline-First  │   Background Sync  │
       │   Save locally   │   Every 15 min     │
       │   first, always  │   via Workmanager   │
       └──────────────────┘────────────────────┘
```

1. **Write:** UI → Hive (instant) → Firebase (async, with retry)
2. **Read:** Hive first (fast) → Firebase sync (background)
3. **Conflict:** Firebase data takes priority on sync
4. **Offline:** `addPendingTask()` queues failed writes for later sync
