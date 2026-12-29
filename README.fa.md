<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/banner-dark.png">
  <img src="docs/banner-light.png" alt="MacBoost" width="100%">
</picture>

<img src="https://img.shields.io/badge/macOS-14%2B-007AFF?style=flat-square&logo=apple&logoColor=white" alt="macOS 14 or later">
<img src="https://img.shields.io/badge/Swift-SwiftUI-7958D6?style=flat-square&logo=swift&logoColor=white" alt="Built with SwiftUI">
<img src="https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-219B9B?style=flat-square" alt="Apple Silicon and Intel">
<a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-218060?style=flat-square" alt="MIT license"></a>

<div dir="rtl">

**[دانلود](../../releases/latest)** &nbsp;·&nbsp; [چه چیزهایی پاک می‌شود](#fa-cleans) &nbsp;·&nbsp; [امنیت](#fa-safety) &nbsp;·&nbsp; [ساخت](#fa-build) &nbsp;·&nbsp; [English](README.md)

</div>

<!-- SCREENSHOTS: remove this line and the matching end line once docs/screenshots has the images
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/cleaner-dark.png">
  <img src="docs/screenshots/cleaner-light.png" alt="صفحهٔ پاک‌سازی: کش‌ها گروه‌بندی شده‌اند و هرکدام چک‌باکس و حجم خودش را دارد" width="900">
</picture>
END SCREENSHOTS -->

</div>

<div dir="rtl">

برنامهٔ MacBoost کش‌های مک شما را فهرست می‌کند، نشان می‌دهد هرکدام چقدر فضا گرفته‌اند و پیش از آنکه چیزی را حذف کنید می‌گوید چقدر فضای آزاد خواهید داشت. رایگان و متن‌باز است و کاملاً آفلاین کار می‌کند.

## امکانات

- **انتخاب با تیک.** هر کش و هر گروه یک چک‌باکس دارد. با هر تیک، فضای قابل آزادسازی تغییر می‌کند.
- **حجم زنده.** حجم‌ها حین اسکن ظاهر می‌شوند و تا وقتی صفحهٔ پاک‌سازی باز است هر دقیقه به‌روز می‌شوند.
- **پیشنهادهای معقول.** گزینهٔ «پیشنهادی» فقط کش‌هایی را تیک می‌زند که خودشان دوباره ساخته می‌شوند و مال برنامه‌هایی هستند که الان باز نیستند.
- **نتیجهٔ صادقانه.** هر مورد قبل و بعد از پاک‌سازی اندازه‌گیری می‌شود. فایلی که حذف نشده، هرگز آزادشده حساب نمی‌شود.
- **پنل نوار منو.** آمار زنده، به‌روزرسانی و پاک‌سازی سریع کش برنامه‌ها یا سیستم.
- **فایل‌های حجیم.** فایل‌های بزرگ را در پوشه‌های انتخابی شما پیدا می‌کند و موارد تیک‌خورده را به سطل زباله می‌برد.
- **نمای کلی سیستم.** پردازنده، فشار حافظه، Swap، فضای ذخیره‌سازی، شبکه، سلامت باتری و برنامه‌هایی که بیشترین حافظه را مصرف می‌کنند.
- **مطابق سلیقهٔ شما.** ظاهر روشن، تیره یا هماهنگ با سیستم. زبان انگلیسی، یا فارسی با چیدمان کامل راست‌به‌چپ.

<!-- SCREENSHOTS: remove this line and the matching end line once docs/screenshots has the images
## اسکرین‌شات‌ها

<table>
  <tr>
    <td align="center" width="50%"><img src="docs/screenshots/menu-bar.png" alt="پنل نوار منو با نشانگرهای زنده و پاک‌سازی سریع" width="340"><br><sub>پاک‌سازی سریع از نوار منو</sub></td>
    <td align="center" width="50%"><img src="docs/screenshots/system.png" alt="صفحهٔ سیستم"><br><sub>نمای کلی سیستم</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/large-files.png" alt="صفحهٔ فایل‌های حجیم"><br><sub>فایل‌های حجیم</sub></td>
    <td align="center"><img src="docs/screenshots/persian.png" alt="صفحهٔ پاک‌سازی به فارسی با چیدمان راست‌به‌چپ"><br><sub>فارسی، راست‌به‌چپ</sub></td>
  </tr>
</table>
END SCREENSHOTS -->

## نصب

1. فایل `MacBoost.dmg` را از [آخرین نسخه](../../releases/latest) دانلود کنید و MacBoost را به Applications بکشید.
2. برنامه را باز کنید. MacBoost توسط اپل notarize نشده است، پس macOS جلوی اجرای اول را می‌گیرد. به <b dir="ltr">System Settings → Privacy &amp; Security</b> بروید و **Open Anyway** را بزنید.
3. اختیاری: همان‌جا **Full Disk Access** را برای MacBoost روشن کنید. بدون آن، Safari، برنامه‌های سندباکس و سطل زباله پنهان می‌مانند.

به macOS 14 یا جدیدتر نیاز دارد. برای فارسی کردن برنامه، زبان را از بخش Settings تغییر دهید.

<a name="fa-cleans"></a>

## چه چیزهایی پاک می‌شود

| گروه | نمونه‌ها | تیک پیش‌فرض |
|---|---|---|
| برنامه‌ها | <code dir="ltr">~/Library/Caches</code>، Slack، Discord و دیگر برنامه‌های Electron | بله، به‌جز کش‌های خود اپل |
| مرورگرها | Safari، Chrome، Firefox، Edge، Brave، Arc، Opera، Vivaldi | بله، اگر بسته باشند |
| ابزارهای توسعه | Xcode DerivedData، Homebrew، npm، Yarn، pip، Composer، CocoaPods، VS Code | بله، به‌جز مواردی که بازسازی‌شان زمان‌بر است |
| برنامه‌های سندباکس | <code dir="ltr">~/Library/Containers/*/Data/Library/Caches</code> | بله، به‌جز برنامه‌های اپل |
| لاگ‌ها | <code dir="ltr">~/Library/Logs</code> | بله |
| سراسری سیستم | <code dir="ltr">/Library/Caches</code>، <code dir="ltr">/Library/Logs</code> (رمز شما را می‌پرسد) | خیر |
| سطل زباله | <code dir="ltr">~/.Trash</code> | خیر |

<a name="fa-safety"></a>

## امنیت

رمزها، کوکی‌ها، تاریخچهٔ مرورگر، اسناد و Xcode Archives هرگز دست نمی‌خورند.

- **فقط فهرست مجاز.** هر مسیر درست پیش از حذف با [SafetyGuard.swift](mhsMacBoost/Engine/SafetyGuard.swift) بررسی می‌شود. هر چیزی که در فهرست نباشد رد می‌شود.
- **بدون غافلگیری از لینک‌ها.** لینک‌های نمادین (symlink) هرگز دنبال نمی‌شوند.
- **رمز شما پیش macOS می‌ماند.** کش‌های سراسری سیستم از پنجرهٔ استاندارد رمز macOS استفاده می‌کنند.
- **چیزی از مک شما خارج نمی‌شود.** بدون درخواست شبکه، آمارگیری یا حساب کاربری.
- **آزموده‌شده.** موتور پاک‌سازی با هر push روی یک پوشهٔ موقت [آزمایش](Tests/EngineTests/main.swift) می‌شود.

> [!NOTE]
> کش‌ها برای همیشه حذف می‌شوند، چون انتقالشان به سطل زباله فضایی آزاد نمی‌کند.
> بعضی برنامه‌ها بار اول پس از پاک شدن کششان کندتر باز می‌شوند.

<a name="fa-build"></a>

## ساخت از سورس

فایل `mhsMacBoost.xcodeproj` را در Xcode 16 یا جدیدتر باز کنید و <b dir="ltr">⌘R</b> را بزنید، یا از ترمینال استفاده کنید:

</div>

```bash
bash scripts/test.sh        # موتور پاک‌سازی را در یک پوشهٔ موقت آزمایش می‌کند
bash scripts/check.sh       # آزمایش، ساخت و باز کردن برنامه
bash scripts/build_dmg.sh   # ساخت فایل DMG در پوشهٔ dist
```

<div dir="rtl">

پس از هر ساخت جدید، شاید macOS دوباره Full Disk Access را بخواهد.

<details>
<summary>ساختار پروژه</summary>

<div dir="ltr">

```
mhsMacBoost/
  App/        entry point
  Core/       localization, formatting, running commands
  Engine/     finding, measuring and deleting (no UI code)
  Stores/     state behind each screen
  UI/         theme, components, screens
  Resources/  bundled fonts
Tests/        checks for the engine
```

</div>

</details>

## مشارکت

از گزارش باگ و pull request استقبال می‌شود. برای افزودن یک محل کش، آن را در [CacheCatalog.swift](mhsMacBoost/Engine/CacheCatalog.swift) قرار دهید، در [SafetyGuard.swift](mhsMacBoost/Engine/SafetyGuard.swift) مجازش کنید و یک بررسی به [تست‌ها](Tests/EngineTests/main.swift) اضافه کنید.

## مجوز

کد با [مجوز MIT](LICENSE) منتشر شده است. فونت‌های همراه برنامه، Poppins و Estedad، مجوز SIL Open Font License 1.1 دارند ([متن مجوزها](mhsMacBoost/Resources/Fonts)).

</div>

<div align="center"><br>ساختهٔ <a href="https://mhsoleymani.ir">محمد حسین سلیمانی</a></div>
