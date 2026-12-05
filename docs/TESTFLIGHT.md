# Як випустити Lumi в TestFlight

Код уже готовий; збірку робить GitHub на своєму Mac. Потрібно один раз налаштувати Apple.

## 1. Акаунт Apple Developer
1. developer.apple.com/programs → **Enroll**, оплата $99/рік (індивідуальний акаунт).
2. Після підтвердження (зазвичай 1–2 дні) відкрийте developer.apple.com/account → **Membership details** і скопіюйте **Team ID** (10 символів).

## 2. Застосунок в App Store Connect
1. appstoreconnect.apple.com → **Apps** → **+** → **New App**.
2. Платформа iOS, назва **Lumi — kosmiczna tabliczka** (або інша вільна), мова Polish.
3. **Bundle ID**: якщо в списку немає `com.yumidesign.tabliczka`, спершу створіть його на
   developer.apple.com → Certificates, IDs & Profiles → Identifiers → **+** → App IDs → App,
   Bundle ID (Explicit) `com.yumidesign.tabliczka`.
4. SKU — будь-який текст, наприклад `lumi001`.

## 3. Ключ App Store Connect API
1. appstoreconnect.apple.com → **Users and Access** → **Integrations** → **App Store Connect API** → **Team Keys** → **+**.
2. Назва `GitHub`, доступ **App Manager** → **Generate**.
3. Скопіюйте **Issuer ID** і **Key ID**, завантажте файл `AuthKey_XXXX.p8` (його можна завантажити лише один раз).

## 4. Секрети в GitHub (ці значення вводите тільки ви)
github.com/yumidesign/MathApp → **Settings** → **Secrets and variables** → **Actions** → **New repository secret**:

| Назва | Значення |
|---|---|
| `APPLE_TEAM_ID` | Team ID з кроку 1 |
| `ASC_KEY_ID` | Key ID з кроку 3 |
| `ASC_ISSUER_ID` | Issuer ID з кроку 3 |
| `ASC_KEY_P8` | весь вміст файлу `.p8` (відкрийте в текстовому редакторі й скопіюйте все) |

## 5. Збірка
github.com/yumidesign/MathApp → **Actions** → **iOS → TestFlight** → **Run workflow**.
Через 15–25 хвилин збірка з'явиться в App Store Connect → TestFlight (ще 10–30 хв обробки).

## 6. Встановити на iPhone доньки
1. App Store Connect → TestFlight → **Internal Testing** → **+** → додайте себе (ваш Apple ID).
2. На iPhone доньки встановіть застосунок **TestFlight** з App Store і увійдіть **своїм** Apple ID
   або додайте Apple ID доньки як тестувальника (група External Testing потребує короткої перевірки Apple).
3. Відкрийте лист-запрошення або TestFlight → **Install**.

Кожна нова збірка (кнопка Run workflow) приходить у TestFlight як оновлення.
