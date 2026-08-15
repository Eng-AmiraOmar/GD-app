# 🎨 UI-DESIGN.md — Design System for Dawaey (NutriSafe)

> **This file defines the visual language of the application.**
> All AI agents must follow these guidelines when creating or modifying UI.

---

## 🌈 Color Palette

### Primary Colors

| Token                  | Hex         | Usage                                |
|------------------------|-------------|--------------------------------------|
| `AppColors.primary`    | `#1B6A5B`   | الأخضر الغامق — الزر الرئيسي، العناوين، الأيقونات المميزة |
| `AppColors.accent`     | `#E67E22`   | البرتقالي — CTAs ثانوية، badges، تحذيرات خفيفة |

### Light Mode

| Token                       | Hex         | Usage                          |
|-----------------------------|-------------|--------------------------------|
| `AppColors.lightBackground` | `#F9FAFB`   | خلفية الصفحة الرئيسية           |
| `AppColors.lightHighlight`  | `#E0F2F1`   | خلفية البطاقات المميزة          |
| `AppColors.lightText`       | `#2C3E50`   | النص الرئيسي                    |
| Card Background              | `#FFFFFF`   | خلفية البطاقات العادية           |
| Divider                      | `#E0E0E0`   | الفواصل والحدود                  |

### Dark Mode — "Forest Dark" 🌲

| Token                         | Hex         | Usage                              |
|-------------------------------|-------------|-------------------------------------|
| `AppColors.darkBackground`    | `#121C1A`   | فحمي-أخضر — الخلفية الرئيسية       |
| `AppColors.darkSurface`       | `#1A2B27`   | سطح الـ AppBar والبطاقات الأساسية   |
| `AppColors.darkCard`          | `#213530`   | بطاقات وحاويات                      |
| `AppColors.darkElevated`      | `#284440`   | Drawer, Dialog, BottomSheet         |
| `AppColors.darkTextPrimary`   | `#E8F5F2`   | أبيض مائل للأخضر — نص رئيسي         |
| `AppColors.darkTextSecondary` | `#9FBFB9`   | رمادي-أخضر — نص ثانوي               |
| `AppColors.darkDivider`       | `#2A4440`   | فاصل خفيف                           |

### Semantic Colors

| Purpose        | Color                                | Usage                     |
|----------------|--------------------------------------|---------------------------|
| Success        | `AppColors.primary` (`#1B6A5B`)      | نجاح العمليات، تأكيدات     |
| Warning        | `AppColors.accent` (`#E67E22`)       | تحذيرات خفيفة              |
| Error/Danger   | `Colors.red[400]`                    | أخطاء، حذف، خطر            |
| Info           | `Colors.blue[400]`                   | معلومات إضافية              |
| Achievement    | Gold gradient                         | إنجازات ومكافآت             |

---

## ✏️ Typography

### Font Family
- **Primary Font:** `Tajawal` (Google Fonts) — يدعم العربية بشكل ممتاز
- **Fallback:** System default
- **Usage:** `GoogleFonts.tajawal()` or `GoogleFonts.tajawalTextTheme()`

### Type Scale

| Style          | Size  | Weight        | Usage                              |
|----------------|-------|---------------|-------------------------------------|
| Display Large  | 32px  | `Bold (700)`  | عناوين الصفحات الرئيسية              |
| Title Large    | 22px  | `SemiBold (600)` | عناوين الأقسام                   |
| Title Medium   | 18px  | `Bold (700)`  | عنوان الـ AppBar                    |
| Body Large     | 16px  | `Regular (400)` | نص رئيسي                          |
| Body Medium    | 14px  | `Regular (400)` | نص ثانوي                          |
| Body Small     | 12px  | `Regular (400)` | تسميات، timestamps                 |
| Label Large    | 18px  | `Bold (700)`  | نصوص الأزرار                        |

### Font Scaling
- الـ `ThemeProvider` يدعم تغيير حجم الخط عبر `fontScale`
- يتم تطبيقه عبر `MediaQuery` → `TextScaler.linear(themeProvider.fontScale)`
- القيمة الافتراضية: `1.0`

---

## 📐 Layout & Spacing

### Spacing System (8-point grid)

| Token    | Value  | Usage                             |
|----------|--------|-----------------------------------|
| `xs`     | 4px    | المسافة بين العناصر الصغيرة        |
| `sm`     | 8px    | padding داخلي بسيط                |
| `md`     | 16px   | padding قياسي للبطاقات             |
| `lg`     | 20px   | padding أفقي للشاشة               |
| `xl`     | 24px   | مسافات بين الأقسام                 |
| `xxl`    | 32px   | مسافة علوية/سفلية كبيرة            |

### Screen Padding
```dart
// Standard screen padding
EdgeInsets.symmetric(horizontal: 20)

// Card padding
EdgeInsets.all(16)

// Button padding
EdgeInsets.symmetric(vertical: 16)

// Input field padding
EdgeInsets.symmetric(horizontal: 20, vertical: 18)
```

### Border Radius

| Element        | Radius  | Usage                   |
|----------------|---------|-------------------------|
| Cards          | `16px`  | جميع البطاقات            |
| Buttons        | `16px`  | الأزرار الرئيسية          |
| Input Fields   | `16px`  | حقول الإدخال              |
| Bottom Sheet   | `20px`  | الأوراق السفلية           |
| Avatar/Circle  | `50%`   | صور الملف الشخصي          |
| Chips/Tags     | `12px`  | العلامات والتصنيفات       |

### Screen Structure Pattern
```
┌──────────────────────────────┐
│         AppBar               │  ← backgroundColor: transparent or surface
│  (title + actions)           │     elevation: 0
├──────────────────────────────┤
│                              │
│   ┌──────────────────────┐   │
│   │   Hero Section       │   │  ← gradient or image background
│   │   (header card)      │   │     rounded corners: 20px
│   └──────────────────────┘   │
│                              │
│   Section Title              │  ← Row(title + "عرض الكل" button)
│   ┌────┐ ┌────┐ ┌────┐      │
│   │Card│ │Card│ │Card│      │  ← horizontal ListView
│   └────┘ └────┘ └────┘      │     height: ~200px
│                              │
│   Section Title              │
│   ┌──────────────────────┐   │
│   │   List Item           │   │  ← vertical ListView
│   ├──────────────────────┤   │
│   │   List Item           │   │
│   └──────────────────────┘   │
│                              │
└──────────────────────────────┘
│     Bottom Navigation Bar    │  ← 5 items with floating animation
└──────────────────────────────┘
```

---

## 🎬 Animation Guidelines

### Animation Library: `flutter_animate`

### Timing

| Animation Type     | Duration  | Curve                 |
|--------------------|-----------|------------------------|
| Fade In            | 400ms     | `Curves.easeOut`       |
| Slide Up           | 500ms     | `Curves.easeOutCubic`  |
| Scale              | 300ms     | `Curves.easeOutBack`   |
| Page Transition    | 300ms     | `Curves.easeInOut`     |
| Staggered List     | +100ms    | Per item delay          |
| Shimmer Loading    | 1500ms    | Loop                    |
| Micro-interaction  | 200ms     | `Curves.easeOut`       |

### Animation Patterns

```dart
// Standard list item entrance
.animate()
  .fadeIn(duration: 400.ms)
  .slideY(begin: 0.3, end: 0, duration: 500.ms, curve: Curves.easeOutCubic)
  .then(delay: 100.ms)  // stagger for lists

// Card hover/press
.animate(onPlay: (controller) => controller.repeat(reverse: true))
  .scale(begin: Offset(1, 1), end: Offset(1.02, 1.02))

// Loading shimmer
Shimmer.fromColors(
  baseColor: isDark ? AppColors.darkCard : Colors.grey[300]!,
  highlightColor: isDark ? AppColors.darkElevated : Colors.grey[100]!,
)
```

### Motion Principles
1. **Subtle:** الأنيميشن يجب أن يكون ناعم ومنعش، ليس مُشتت
2. **Purposeful:** كل حركة لها هدف (إرشاد النظر، تأكيد العملية)
3. **Staggered:** عناصر القوائم تظهر بتتابع مع تأخير 100ms بين كل عنصر
4. **Responsive:** تأثيرات الضغط والتمرير سريعة (200ms أو أقل)

---

## 🧩 Component Design Patterns

### Cards (البطاقات)

```dart
// Standard Card
Container(
  decoration: BoxDecoration(
    color: isDark ? AppColors.darkCard : Colors.white,
    borderRadius: BorderRadius.circular(16),
    boxShadow: isDark ? [] : [
      BoxShadow(
        color: Colors.black.withOpacity(0.05),
        blurRadius: 10,
        offset: Offset(0, 4),
      ),
    ],
  ),
  padding: EdgeInsets.all(16),
)
```

### Buttons (الأزرار)

```dart
// Primary Button — defined in AppTheme
ElevatedButton(
  style: ElevatedButton.styleFrom(
    backgroundColor: AppColors.primary,
    foregroundColor: Colors.white,
    elevation: 2,
    padding: EdgeInsets.symmetric(vertical: 16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    textStyle: GoogleFonts.tajawal(fontWeight: FontWeight.bold, fontSize: 18),
  ),
)

// Secondary/Outline Button
OutlinedButton(
  style: OutlinedButton.styleFrom(
    side: BorderSide(color: AppColors.primary),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  ),
)
```

### Input Fields (حقول الإدخال)

```dart
// Defined in AppTheme._buildInputTheme()
InputDecoration(
  filled: true,
  fillColor: isDark ? AppColors.darkSurface : Colors.white,
  contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 18),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide.none,
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: AppColors.primary, width: 2),
  ),
  prefixIconColor: AppColors.primary,
)
```

### Bottom Navigation Bar

```dart
// Floating style with physics-based animation
// 5 items: الرئيسية، المتاجر، المفضلة، الملف الشخصي، الإعدادات
// Active item: AppColors.primary with slight scale animation
// Inactive item: grey/secondary color
```

### Section Headers (عناوين الأقسام)

```dart
// Pattern: Title on right, "عرض الكل" button on left (RTL)
Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    Text('عنوان القسم', style: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.bold,
      color: isDark ? AppColors.darkTextPrimary : AppColors.lightText,
    )),
    TextButton(
      onPressed: () {},
      child: Text('عرض الكل', style: TextStyle(color: AppColors.primary)),
    ),
  ],
)
```

---

## 📱 Responsive Design

### Breakpoints

| Device    | Width        | Strategy                    |
|-----------|-------------|------------------------------|
| Mobile    | < 600px     | Single column, full-width cards |
| Tablet    | 600-1024px  | 2-column grid for cards      |
| Desktop   | > 1024px    | 3-column grid, sidebar nav   |

### RTL Support
- التطبيق يدعم العربية كلغة أساسية (RTL)
- استخدم `TextDirection.rtl` عند الحاجة
- تجنب `left/right` padding — استخدم `start/end` بدلاً منها
- Icons تنعكس تلقائياً مع Material

---

## 🎨 Gradient Patterns

```dart
// Hero Section Gradient
LinearGradient(
  colors: [AppColors.primary, AppColors.primary.withOpacity(0.8)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
)

// Achievement/Gold Gradient
LinearGradient(
  colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
)

// Dark Card Subtle Gradient
LinearGradient(
  colors: [AppColors.darkCard, AppColors.darkSurface],
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
)
```

---

## 🖼️ Iconography

### Icon Libraries
1. **Material Icons** — أيقونات أساسية (`Icons.xxx`)
2. **Font Awesome** — أيقونات إضافية (`FontAwesomeIcons.xxx`)

### Icon Sizing

| Context          | Size  |
|------------------|-------|
| AppBar actions   | 24px  |
| Navigation bar   | 26px  |
| Card icons       | 20px  |
| Feature icons    | 40px  |
| Empty state      | 64px  |

### Icon Colors
- **Active/Primary:** `AppColors.primary`
- **Inactive:** `Colors.grey` or `AppColors.darkTextSecondary`
- **On primary bg:** `Colors.white`
- **Danger:** `Colors.red[400]`

---

## 🌙 Dark Mode Rules

1. **لا تستخدم أسود نقي** (`#000000`) — استخدم `AppColors.darkBackground` (`#121C1A`)
2. **البطاقات** يجب أن تكون أفتح من الخلفية بدرجة واحدة
3. **الظلال** يجب إزالتها في الوضع الداكن (لأنها غير مرئية)
4. **النصوص** تستخدم `darkTextPrimary` للرئيسي و `darkTextSecondary` للثانوي
5. **الحدود** تستخدم `darkDivider` بدلاً من `Colors.grey`
6. **اختبر دائماً** الواجهة في كلا الوضعين (فاتح/غامق)

---

## ✅ Design Checklist for New Screens

- [ ] يستخدم `AppColors` حصرياً (بدون ألوان hardcoded)
- [ ] يدعم Dark Mode بشكل كامل عبر `Theme.of(context).brightness`
- [ ] يستخدم خط `Tajawal` عبر `GoogleFonts`
- [ ] يحتوي على `Shimmer` loading states
- [ ] يحتوي على `flutter_animate` entrance animations
- [ ] يدعم RTL بشكل صحيح
- [ ] Border radius = `16px` للبطاقات والأزرار
- [ ] يتبع 8-point spacing grid
- [ ] Empty state مصمم بشكل جيد (أيقونة + نص)
- [ ] Error state واضح ومفيد
