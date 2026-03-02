# القرآن الكريم - فيديوهات سينمائية 4K

![Quran Video Banner](https://i.imgur.com/your-banner-placeholder.png)

> سكريبت احترافي لإنشاء فيديوهات قرآن مع تلاوات وتأثيرات بصرية سينمائية فائقة الجودة بدقة 4K.  
> الإصدار: 2.0 | يدعم Termux (Android) و Linux (Ubuntu/Debian/Fedora/Arch)

---

## 🕌 الميزات الرئيسية

- تحميل تلاوات القرآن الكريم من **YouTube** أو استخدام ملفات صوتية محلية.  
- تحسين الصوت تلقائيًا باستخدام **SoX** (تقليل الضوضاء، Bass، Reverb، Compand، تطبيع).  
- إضافة Fade In/Out للصوت وتحويله إلى AAC 320kbps.  
- جلب فيديوهات خلفية عالية الجودة من **Pexels API** (HD / 4K).  
- دمج الفيديوهات لتتناسب مع مدة التلاوة.  
- تأثيرات سينمائية متقدمة:
  - تثبيت الفيديو (Stabilization)
  - تأثير Ken Burns (Zoom بطيء)
  - Color Grading, Vignette, Grain, Sharpen
  - Fade In/Out للفيديو
- إضافة نصوص عربية للسورة والقارئ بخط ذهبي مع ظل وحواف.  
- إخراج فيديو نهائي بدقة 4K جاهز للمشاركة أو النشر.  

---

## ⚙️ المتطلبات

- **نظام التشغيل**: Termux (Android) / Linux (Ubuntu, Debian, Fedora, Arch)  
- **أدوات مطلوبة**:
  - `ffmpeg` – معالجة الفيديو والصوت  
  - `curl` – جلب الملفات والبيانات من الإنترنت  
  - `jq` – التعامل مع JSON (Pexels API)  
  - `imagemagick` – إنشاء نصوص عربية وصور  
  - `sox` – تحسين الصوت  
  - `yt-dlp` – تحميل التلاوات من YouTube  
  - `bc` – العمليات الحسابية  

---

## 🛠️ التثبيت

### 1️⃣ Termux (Android)
```bash
pkg update -y
pkg upgrade -y
pkg install -y ffmpeg curl jq imagemagick sox yt-dlp bc
