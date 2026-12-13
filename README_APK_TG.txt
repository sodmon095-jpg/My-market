MY MARKET — БАСТАИ ПУРРАИ ЛОИҲА ВА СОХТАНИ APK

Дар ин баста ҳам веб-барномаи My Market, ҳам SQL-и Supabase ва ҳам танзимоти сохтани APK ҷойгир шудаанд.

ФАЙЛҲОИ МУҲИМ:
- index.html ва config.js — барнома
- install_database.sql / setup.sql / migration_payment.sql — базаи маълумот
- make_admin.sql — таъини администратор (пеш аз иҷро email-и худро ворид кунед)
- package.json ва capacitor.config.json — омодасозии Android
- .github/workflows/android-apk.yml — сохтани APK тавассути GitHub Actions

АГАР ФАЙЛҲОИ АСОСӢ АЛЛАКАЙ ДАР РЕПОЗИТОРИИ my-market БОР ШУДА БОШАНД:
1. Ба решаи репозиторӣ файлҳои package.json ва capacitor.config.json-ро илова кунед.
2. Папкаи .github/workflows-ро низ илова кунед, то android-apk.yml дар ҳамин роҳ бошад.
3. Commit changes кунед.
4. Actions → Build My Market Android APK → Run workflow.
5. Пас аз сабз шудани иҷро (Success), Artifacts → My-Market-Android-APK-ро зеркашӣ кунед.
6. ZIP-ро кушоед ва app-debug.apk-ро насб кунед.

ЭЗОҲҲОИ МУҲИМ:
- Ин workflow APK-и санҷишӣ (debug) месозад. Барои Google Play APK/AAB-и release бо имзои махсус лозим аст.
- Барнома барои воридшавӣ, маҳсулот ва фармоиш ба интернет ва Supabase ниёз дорад.
- Пардохти онлайн ҳоло фаъол/пайваст нест; пардохти нақдӣ истифода мешавад. Танҳо пур кардани Merchant ID ё Public Key пардохти воқеиро фаъол намекунад.
- Калиди sb_secret ё service_role-ро ҳеҷ гоҳ ба config.js, GitHub ё APK нагузоред.
- APK ҳоло аз ҷониби GitHub сохта мешавад; ин ZIP худ APK нест.
