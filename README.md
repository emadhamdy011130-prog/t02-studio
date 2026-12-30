# T02 Studio — Inkax T02 Companion (Android / Flutter)

تطبيق أندرويد احترافي (مبني بـ **Flutter 3.50 + Native Kotlin**) مخصّص لسماعة **Inkax T02 (النسخة العادية)**.  
A sleek, honest, zero-bloat Android companion app engineered specifically for standard **Inkax T02** earbuds.

---

## ✨ المميزات / Features

### 1. الرئيسية وكارت الاتصال (Home & AirPods-style Pop-up)
- رسومات مخصصة (`CustomPainter`) لسماعات **Inkax T02** والعلبة مع أنيميشن وإمكانية الضغط على اليمين أو اليسار لتشغيل نغمة تحقق سريعة.
- عرض حالة الاتصال، إشارة البلوتوث (`RSSI dBm`)، وبروتوكولات الصوت (`A2DP`, `HFP`, `AVRCP`, `BLE 0x004C`).
- قراءة مستوى البطارية الحقيقية (`HFP`، أو `L / R / Case` منفصلين تلقائياً لو نسختك بتبث `BLE 0x004C`).
- كارت اتصال منبثق أصلي (**Native Android Pop-up Activity**) يظهر تلقائياً عند الاتصال أو للتجربة الفورية.
- تحكم في الميديا (`Prev / Play-Pause / Next`) ومستوى الصوت مع تنبيه حماية السمع.
- **وضع معاينة (Demo Mode)** اختياري لتجربة كل الشاشات والأنيميشن قبل الاقتران.

### 2. مختبر الصوت الاحترافي (Sound Lab)
- معالج صوت نظام أندرويد حقيقي عبر **`DynamicsProcessing` (Android 9+)** مع 8 نطاقات تردد (`60Hz – 14kHz`) ومانع تشويش (`Peak Limiter`) وموازنة حقيقية (`L / R Balance`)، مع Fallback تلقائي لـ `Equalizer` الكلاسيكي.
- **`Bass Boost` + `3D Virtualizer` + `Loudness Enhancer`**.
- منحنى EQ تفاعلي بالسحب المباشر، مع 7 أوضاع جاهزة (بما فيها `T02 Signature`) + حفظ/حذف أوضاعك المخصصة.
- مولّد نغمات PCM حقيقي لاختبار اليسار، اليمين، الستيريو، البيس `65Hz`، ومسح ترددي (`80Hz → 8kHz`).

### 3. رادار والبحث عن السماعة (Find My Radar)
- رادار BLE تفاعلي مباشر مع قوة الإشارة `dBm` ومنطقة القرب ورسم بياني `Sparkline`.
- صفارة عثور بتردد عالٍ (`Left` / `Right` / `Both`) مع خيار رفع الصوت تدريجياً لحماية الأذن.
- حفظ آخر موقع GPS تلقائياً عند فصل السماعة + فتح مباشر في Google Maps.
- تنبيه واهتزاز فوري عند فصل السماعة.

### 4. مختبر فحص الشريحة (Chipset & Protocol Lab)
- فحص حقيقي لأجهزة Bluetooth Classic المقترنة والـ UUIDs الخاصة بها (`JieLi RCSP AE00/FD00`, `Apple AAP`, `SPP`, `A2DP`, `HFP`, `AVRCP`).
- ماسح BLE مباشر مع محلّل باكتات **Apple Continuity `0x004C`** (لعرض الـ `Model ID` ونسب `L/R/Case` و`raw hex`).
- مستكشف خدمات **GATT** (بما فيها `0x180F Battery Service`).
- مصفوفة قدرات حية + نسخ تقرير فحص `JSON` كامل للحافظة.

### 5. تكاملات أندرويد والإعدادات (OS Integrations & Settings)
- **Home Screen Widget** يعرض الحالة والبطارية وأزرار `EQ` / `Find` / `Card`.
- **Quick Settings Tile** في شريط الإشعارات السريع.
- خدمة مراقبة في الخلفية (`T02MonitorService`) مع تنبيه انخفاض البطارية واستثناء من توفير البطارية.
- دليل أزرار اللمس المرجعي لـ Inkax T02 + إحصائيات الاستخدام ومعدل استهلاك البطارية لآخر 7 أيام.
- دعم كامل للعربية (`RTL`) والإنجليزية (`LTR`) و3 ثيمات (`Obsidian` / `AMOLED` / `Light`).

---

## 🔍 شفافية تقنية (Hardware Honesty)
سماعة **Inkax T02 العادية** تستخدم غالباً شريحة اقتصادية (`JL6973` / `JLD4`) بدون SDK رسمي، لذلك **لا يحتوي التطبيق على أزرار وهمية** لميزات غير مدعومة هاردوير مثل ANC أو Firmware Flash أو تخصيص لمسات الفيرموير. كل زر داخل التطبيق يعمل فعلياً عبر APIs أندرويد والبلوتوث الحقيقية.

---

## 📲 طريقة التثبيت (Install APK)
1. افتح صفحة **Releases** وحمّل ملف `app-release.apk`.
2. اسمح بتثبيت التطبيقات من هذا المصدر (Install unknown apps).
3. عند أول فتح، فعّل صلاحيات **البلوتوث والموقع والإشعارات** عشان تشتغل قراءة البطارية، الرادار، وحفظ آخر مكان.
4. (اختياري) فعّل صلاحية **الظهور فوق التطبيقات** عشان كارت الـ Pop-up يظهر فوق أي شاشة لما السماعة تتصل.

---

## 🛠 بناء المشروع محلياً (Build from Source)
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
Output APK: `build/app/outputs/flutter-apk/app-release.apk`
