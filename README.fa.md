<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/banner-dark.png">
  <img src="docs/banner-light.png" alt="MacBoost" width="100%">
</picture>

<img src="https://img.shields.io/badge/macOS-14%2B-007AFF?style=flat-square&logo=apple&logoColor=white" alt="macOS 14 or later">
<img src="https://img.shields.io/badge/Swift-SwiftUI-7958D6?style=flat-square&logo=swift&logoColor=white" alt="Built with SwiftUI">
<img src="https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-219B9B?style=flat-square" alt="Apple Silicon and Intel">
<a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-218060?style=flat-square" alt="MIT license"></a>

**[دانلود](../../releases/latest)** &nbsp;·&nbsp; [English](README.md)

<img src="docs/screenshots/persian.png" alt="صفحهٔ پاک‌سازی به فارسی" width="900">

</div>

<div dir="rtl">

MacBoost کش‌های مک شما را فهرست می‌کند، حجم هرکدام را نشان می‌دهد و پیش از حذف می‌گوید چقدر فضای آزاد خواهید داشت. رایگان و متن‌باز است و کاملاً آفلاین کار می‌کند.

## امکانات

- **انتخاب با تیک:** هر کش و هر گروه چک‌باکس دارد و با هر تیک، فضای قابل آزادسازی همان لحظه تغییر می‌کند.
- **حجم زنده:** حجم‌ها حین اسکن ظاهر می‌شوند و تا وقتی صفحهٔ پاک‌سازی باز است هر دقیقه به‌روز می‌شوند.
- **پیشنهاد امن:** گزینهٔ «پیشنهادی» فقط کش‌هایی را تیک می‌زند که خودشان دوباره ساخته می‌شوند و برنامه‌شان باز نیست.
- **نتیجهٔ واقعی:** هر مورد قبل و بعد از پاک‌سازی اندازه‌گیری می‌شود؛ فایلی که حذف نشده حساب نمی‌شود.
- **نوار منو:** آمار زنده، به‌روزرسانی و پاک‌سازی سریع کش برنامه‌ها یا سیستم.
- **فایل‌های حجیم:** پیدا کردن فایل‌های بزرگ و انتقال موارد انتخابی به سطل زباله.
- **سیستم:** پردازنده، فشار حافظه، Swap، دیسک، شبکه، سلامت باتری و پرمصرف‌ترین برنامه‌ها.
- **ظاهر:** حالت روشن، تیره یا پیروی از سیستم؛ فارسی با چیدمان کامل راست‌به‌چپ و انگلیسی.

## نصب

به macOS 14 یا بالاتر نیاز دارد.

1. فایل `MacBoost.dmg` را از [آخرین نسخه](../../releases/latest) بگیرید و برنامه را به Applications بکشید.
2. برنامه توسط اپل notarize نشده، پس اجرای اول مسدود می‌شود. در **System Settings → Privacy & Security** گزینهٔ **Open Anyway** را بزنید.
3. اختیاری: همان‌جا **Full Disk Access** را برای MacBoost روشن کنید تا Safari، برنامه‌های سندباکس و سطل زباله هم دیده شوند.

زبان را از بخش Settings به فارسی تغییر دهید.

## امنیت

رمزها، کوکی‌ها، تاریخچهٔ مرورگر، اسناد و Xcode Archives دست نمی‌خورند.

- حذف فقط در مسیرهای یک فهرست مجاز انجام می‌شود و هر مسیر دیگری رد می‌شود.
- لینک‌های نمادین (symlink) دنبال نمی‌شوند.
- رمز مدیر را خود macOS می‌پرسد و برنامه آن را نمی‌بیند.
- برنامه هیچ درخواست شبکه‌ای ندارد.
- کش‌ها برای همیشه حذف می‌شوند، چون انتقالشان به سطل زباله فضایی آزاد نمی‌کند.

## ساخت از سورس

پروژه را با Xcode 16 یا جدیدتر باز کنید و **⌘R** را بزنید، یا در ترمینال:

</div>

```bash
bash scripts/test.sh
bash scripts/build_dmg.sh
```

<div dir="rtl">

## مجوز

کد با مجوز [MIT](LICENSE) منتشر شده است. فونت‌های Poppins و Estedad مجوز SIL OFL 1.1 دارند.

</div>

<div align="center"><br>ساختهٔ <a href="https://mhsoleymani.ir">محمد حسین سلیمانی</a></div>
