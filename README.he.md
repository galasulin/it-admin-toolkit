<p align="center"><a href="https://galasulin.github.io/it-admin-toolkit/"><img src="docs/showcase/hero.png" alt="ארגז כלים IT: ממשק Web מקומי בעברית ובאנגלית עם 67 כלי ניהול ו-27 סקריפטי PowerShell עצמאיים" width="100%"></a></p>

<div align="center">

# IT Admin Toolkit

**ממשק Web מקומי בעברית ובאנגלית עם 67 כלי ניהול, ועוד 27 סקריפטי PowerShell שנבדקו בשטח, מניהול ה-IT של רשת מכונים עם כמה סניפים.**

🇬🇧 [English](README.md) · 🇮🇱 עברית

<img src="https://img.shields.io/badge/PowerShell-5.1-5391FE?style=for-the-badge&logo=powershell&logoColor=white" alt="PowerShell 5.1"/>
<img src="https://img.shields.io/badge/Windows-10%20%7C%2011%20%7C%20Server-0078D4?style=for-the-badge&logo=windows&logoColor=white" alt="Windows"/>
<img src="https://img.shields.io/badge/SQL%20Server-backups-CC2927?style=for-the-badge&logo=microsoftsqlserver&logoColor=white" alt="SQL Server"/>
<img src="https://img.shields.io/badge/Microsoft%20365-Exchange%20Online-D83B01?style=for-the-badge&logo=microsoft&logoColor=white" alt="Microsoft 365"/>

<a href="https://github.com/galasulin/it-admin-toolkit/actions/workflows/ci.yml"><img src="https://github.com/galasulin/it-admin-toolkit/actions/workflows/ci.yml/badge.svg" alt="CI"/></a>
<img src="https://img.shields.io/badge/version-1.0.1-2457D6?style=flat" alt="version 1.0.1"/>
<img src="https://img.shields.io/badge/scripts-27-555555?style=flat" alt="27 scripts"/>
<img src="https://img.shields.io/badge/app%20tools-67-2457D6?style=flat" alt="67 app tools"/>
<img src="https://img.shields.io/badge/safe%20by%20default-WhatIf%20%2F%20dry--run-2E7D32?style=flat" alt="safe by default"/>
<img src="https://img.shields.io/badge/license-MIT-blue?style=flat" alt="MIT"/>
<img src="https://img.shields.io/badge/status-maintained-brightgreen?style=flat" alt="status"/>

[**דף חי**](https://galasulin.github.io/it-admin-toolkit/) · [מסכים](#מסכים) · [ארכיטקטורה](#ארכיטקטורה) · [טכנולוגיה](#פרמטרים-טכניים)

</div>

<div dir="rtl" align="right">

## במבט מהיר

| | |
|---|---|
| **סוג** | אפליקציית ניהול מקומית (שרת PowerShell, ממשק React) וספריית סקריפטים עצמאיים ב-PowerShell ו-T-SQL |
| **סטטוס** | בשימוש שוטף ובתחזוקה |
| **סטאק** | PowerShell 5.1 · ‏`HttpListener` · ‏WinRM · ‏React 19 · ‏Vite 8 · ‏GSAP · חלון WPF חלופי |
| **התפקיד שלי** | כתבתי הכול: כל כלי וסקריפט, האפליקציה, הממשק ודף התיעוד |
| **דמו חי** | [galasulin.github.io/it-admin-toolkit](https://galasulin.github.io/it-admin-toolkit/) (קטלוג של כל הכלים והסקריפטים) |
| **שפות** | עברית ואנגלית (האפליקציה והדוחות) · אנגלית (סקריפטים ו-comment-based help) |

## מסכים

<table>
<tr>
<td width="50%"><a href="docs/screenshots/app-home.png"><img src="docs/screenshots/app-home.png" alt="מסך הבית" width="100%"></a><br><sub><b>מסך הבית</b> · צ'קליסט אחרון, מועדפים, הרצות אחרונות</sub></td>
<td width="50%"><a href="docs/screenshots/app-tool-result.png"><img src="docs/screenshots/app-tool-result.png" alt="כלי קריאה, אחרי הרצה" width="100%"></a><br><sub><b>כלי קריאה, אחרי הרצה</b> · תוצאות בצבעים, סינון, HTML / אקסל / העתקה</sub></td>
</tr>
<tr>
<td width="50%"><a href="docs/screenshots/app-confirm-change.png"><img src="docs/screenshots/app-confirm-change.png" alt="כלי שינוי: חלון האישור" width="100%"></a><br><sub><b>כלי שינוי: חלון האישור</b> · בדיוק מה ירוץ ועל איזה יעד, לפני "הרץ"</sub></td>
<td width="50%"><a href="docs/screenshots/app-confirm-sensitive.png"><img src="docs/screenshots/app-confirm-sensitive.png" alt="כלי רגיש: האישור הראשון" width="100%"></a><br><sub><b>כלי רגיש: האישור הראשון</b> · מוצג רק על המסך; שמירה לקובץ מבקשת אישור נוסף</sub></td>
</tr>
<tr>
<td width="50%"><a href="docs/screenshots/app-system-check.png"><img src="docs/screenshots/app-system-check.png" alt="בדיקת מערכת" width="100%"></a><br><sub><b>בדיקת מערכת</b> · מה חסר במחשב הזה, והפקודה שמסדרת</sub></td>
<td width="50%"><a href="docs/screenshots/app-settings.png"><img src="docs/screenshots/app-settings.png" alt="הגדרות" width="100%"></a><br><sub><b>הגדרות</b> · שרתים, יעדים וגיבויים, בלי לערוך קובץ</sub></td>
</tr>
<tr>
<td width="50%"><a href="docs/screenshots/app-palette.png"><img src="docs/screenshots/app-palette.png" alt="חיפוש מהיר (Ctrl+K)" width="100%"></a><br><sub><b>חיפוש מהיר (Ctrl+K)</b> · כל הכלים, לפי שם או תיאור</sub></td>
<td width="50%"><a href="docs/screenshots/app-dark.png"><img src="docs/screenshots/app-dark.png" alt="מצב כהה" width="100%"></a><br><sub><b>מצב כהה</b> · לפי הגדרת Windows</sub></td>
</tr>
<tr>
<td width="50%"><a href="docs/screenshots/app-morning-report.png"><img src="docs/screenshots/app-morning-report.png" alt="דוח בוקר (HTML)" width="100%"></a><br><sub><b>דוח בוקר (HTML)</b> · הצ'קליסט נשמר כדוח, הבעיות קודם</sub></td>
<td width="50%"><a href="docs/screenshots/app-home-en.png"><img src="docs/screenshots/app-home-en.png" alt="אותה אפליקציה באנגלית" width="100%"></a><br><sub><b>אותה אפליקציה באנגלית</b> · כפתור אחד מחליף שפה</sub></td>
</tr>
</table>

<sub>צולם מהאפליקציה האמיתית שרצה מקומית עם config של דמו (Demo Org · demo.local, ‏SRV-DEMO-01, ‏PC-DEMO-07). רצו רק כלי קריאה, על המחשב המקומי; כלי שינוי וכלי רגיש מוצגים בחלון האישור, ואחריו בוטלו.</sub>

## מה זה

רוב סקריפטי הניהול חיים כקובצי ‎`.bat`‎ חד-פעמיים על שולחן העבודה, מלאים בשמות שרתים ותיקיות משותפות. הריפו הזה הוא האוסף שלי, שנכתב לאורך שנים של תמיכה בסניפים, בשרתים ובמשתמשים, אחרי ניקוי כך שכל אחד יכול להריץ אותו: **אין סביבה קשיחה בקוד, כל ערך הוא פרמטר, וכל שינוי אפשר לראות מראש**. קובצי batch ישנים נכתבו מחדש ב-PowerShell כשזה הפך אותם לבטוחים או פשוטים יותר.

יש בו שני חלקים. ‏`app/` הוא ממשק Web מקומי, בעברית ובאנגלית, שמריץ **67 כלים ב-11 קטגוריות** על המחשב הזה, על כל מחשב בדומיין דרך WinRM, או על ה-Domain Controller. בתיקיות הסקריפטים יש **27 סקריפטים עצמאיים** לגיבויי SQL Server, ‏Microsoft 365, ‏Windows Update, ‏Outlook, רשת, עמדות קצה ו-AD.

## יכולות מרכזיות

### האפליקציה: 67 כלים ב-11 קטגוריות

| קטגוריה | כלים | דוגמאות |
|---|:-:|---|
| תחנות עבודה: אבחון | 13 | מידע מערכת, מצב דיסקים ו-SMART, ממתין לאתחול, היסטוריית מסכים כחולים, התקנים עם תקלה, כשירות ל-Windows 11, קובצי PST/OST גדולים |
| תחנות עבודה: תיקונים | 12 | ניקוי DNS ורישום מחדש, איפוס Windows Update, ‏DISM + SFC, איפוס Cache של Teams, תיקון העתק-הדבק ב-RDP, אתחול מתוזמן, נקודת שחזור |
| הקמה ושדרוגים | 5 | התקנת תוכנות סטנדרטיות ב-winget, תוכנות עם עדכון, עדכון הכול, שינוי שם וצירוף לדומיין, שדרוג Windows |
| מדפסות | 3 | מצב מדפסות ותורים, תיקון Spooler, הוספת מדפסת רשת לכל המשתמשים |
| שרתים | 5 | בדיקת בריאות שרת, סטטוס גיבויי SQL, ‏Jobs של SQL Agent, תעודות שעומדות לפוג, שיתופים פתוחים מדי |
| משתמשים ו-AD | 8 | חיפוש משתמש, משתמשים נעולים, שחרור נעילה, איפוס סיסמה, משתמש חדש לפי תבנית, השבתת עובד שעוזב, חברי קבוצה, חשבונות לא פעילים |
| Office 365 | 6 | חברי רשימת תפוצה, העברות מייל חשודות, הרשאות לתיבות, גודל תיבות, רישיונות, מצב MFA |
| אבטחה | 4 | ‏Local Admins, מצב BitLocker, מצב Defender, כניסות שנכשלו (מה-DC) |
| רגיש (מוצג רק על המסך) | 5 | סיסמאות Wi-Fi שמורות, מפתחות רישיון, מפתחות שחזור BitLocker (מקומי / AD), בדיקת קובץ ב-VirusTotal |
| רשת | 3 | בדיקת חיבור ופורטים, בדיקת גישה ב-WinRM, סריקת מכשירים ברשת |
| דוחות | 3 | צ'קליסט בוקר לכל השרתים, מלאי מחשבים, הפעלת דוח בוקר אוטומטי |

- **מודל סיכון בקוד:** כל כלי ב-`catalog.json` מסומן `read` ‏(39), ‏`change` ‏(23) או `sensitive` ‏(5). כלי קריאה רצים מיד. כלי שינוי מציגים בדיוק מה יקרה, על איזה יעד ועם אילו פרמטרים, ורצים רק אחרי "כן". כלים רגישים מבקשים אישור לפני ההצגה, ואישור נוסף לפני שמירה לקובץ.
- **אין מחיקות:** התיקיות של Windows Update ו-Teams מקבלות שם חדש, עובד שעוזב מושבת ולא נמחק, ועבודות הדפסה תקועות עוברות לתיקיית גיבוי. החריג היחיד, ניקוי קבצים זמניים, כתוב במפורש בחלון האישור.
- **יומן ביקורת:** כל הרצה נרשמת ב-`logs\toolkit-YYYY-MM.log`: מי, מתי, איזה כלי, על איזה יעד, עם אילו פרמטרים ומה התוצאה. תוכן התוצאות לא נרשם, כך שסיסמאות ומפתחות לא מגיעים ללוג.
- **סיסמאות:** איפוס סיסמה ומשתמש חדש מקבלים סיסמה זמנית אקראית שמוצגת פעם אחת, עם חובת החלפה בכניסה הבאה.
- **ייצוא ודוחות:** תוצאות נשמרות ל-CSV או HTML. צ'קליסט הבוקר יכול לרוץ כמשימה מתוזמנת בימים א'-ה' ושומר `reports\daily-YYYYMMDD-HHMM.html`.
- **תוצאות ישרות:** כשרק חלק מהעבודה הצליח, המסך, היומן והדוח כותבים "חלקי".
- **ייצוא בטוח:** ערך ש-Excel היה מריץ כנוסחה נשמר כטקסט.
- **ביום-יום:** מועדפים, היסטוריה עם "הרץ שוב", והתראה כשכלי ארוך מסתיים.
- **הפעלה ראשונה:** הגדרה בשלושה שלבים עם בדיקת חיבור, ובדיקת מערכת שמראה מה חסר ואיך מסדרים.
- **מתקין:** התוכנה נשמרת במקום שרק מנהל יכול לשנות. אפשר גם להריץ בלי התקנה.
- **‏Ctrl+K** פותח חיפוש מהיר בכל הכלים. יש מצב בהיר וכהה, והגופנים מותקנים מקומית, כך שהממשק עובד גם בלי אינטרנט.

### הסקריפטים: 27 ב-7 תיקיות

#### SQL Server: [`sql/`](sql)

| סקריפט | מה הוא עושה |
|---|---|
| [`Backup-SqlDatabases.ps1`](sql/Backup-SqlDatabases.ps1) | גיבוי FULL / DIFF / LOG עם `CHECKSUM`, דחיסה ו-`COPY_ONLY` לבחירה, ‏`RESTORE VERIFYONLY` על כל קובץ, ניקוי ישנים שמוחק רק את תבנית הקבצים שלו ורק אחרי גיבוי מאומת, וקובץ לוג. |
| [`New-SqlBackupJob.sql`](sql/New-SqlBackupJob.sql) | ‏T-SQL: פרוצדורת גיבוי כללית (דחיסה, CHECKSUM, ‏`RESTORE VERIFYONLY`, ניקוי ישנים) ו-Job יומי ב-SQL Server Agent, לשרתים שבהם הגיבוי צריך לרוץ בתוך SQL Server. |
| [`Invoke-BackupRetention.ps1`](sql/Invoke-BackupRetention.ps1) | שמירת גיבויים בשיטת סב-אב-בן (10 יומיים / 4 שבועיים / 3 חודשיים) לכל מסד. הרצת ניסיון כברירת מחדל; **לעולם לא נוגע בגיבויי LOG**. |
| [`Invoke-SqlFile.ps1`](sql/Invoke-SqlFile.ps1) | מריץ קובץ ‎`.sql`‎ (מפוצל לפי `GO`) בהזדהות Windows ושומר כל הודעה ותוצאה ללוג ראיות, בלי `sqlcmd`. |

#### Microsoft 365 / Exchange Online: ‏[`m365/`](m365)

| סקריפט | מה הוא עושה |
|---|---|
| [`Export-DistributionLists.ps1`](m365/Export-DistributionLists.ps1) | מייצא את כל רשימות התפוצה (ואפשר גם קבוצות Microsoft 365) עם החברים, הבעלים וההגדרות ל-**Excel** ‏(ImportExcel), או ל-CSV כשהמודול חסר. אפשר לפרוש רשימות מקוננות. |
| [`Set-AppMailSendScope.ps1`](m365/Set-AppMailSendScope.ps1) | מגביל אפליקציית Entra לשלוח מייל **רק** בשם תיבות שנבחרו (RBAC for Applications) ומוכיח זאת בבדיקה חיובית ושלילית. |
| [`Watch-AppSecretExpiry.ps1`](m365/Watch-AppSecretExpiry.ps1) | התראה יומית לפני שפג תוקף ה-Client Secret של אפליקציה (לוג, Event Log, חלון קופץ). בלי זה האינטגרציה נעצרת בשקט. |
| [`Set-OneDrivePolicies.ps1`](m365/Set-OneDrivePolicies.ps1) | התחברות שקטה ל-OneDrive, ‏Files On-Demand וסף התראה להורדה גדולה, דרך מפתחות policy, למחשבים לא מנוהלים. |

#### Windows Update: ‏[`windows-update/`](windows-update)

| סקריפט | מה הוא עושה |
|---|---|
| [`Reset-WindowsUpdate.ps1`](windows-update/Reset-WindowsUpdate.ps1) | התיקון הקלאסי: עצירת שירותים, שינוי שם ל-`SoftwareDistribution` ו-`catroot2`, הפעלה מחדש, ולבחירה DISM + SFC וסריקה חדשה. ‏`-StopOnly` רק עוצר את השירות. |
| [`Remove-WindowsUpdatePackage.ps1`](windows-update/Remove-WindowsUpdatePackage.ps1) | מסיר עדכון בעייתי לפי KB **או לפי שם חבילת DISM** (עובד גם על עדכוני RollupFix מצטברים ש-`wusa` לא מסיר), ואפשר להשהות עדכונים. |

#### Outlook: ‏[`outlook/`](outlook)

| סקריפט | מה הוא עושה |
|---|---|
| [`Backup-OutlookData.ps1`](outlook/Backup-OutlookData.ps1) | מעתיק חתימות, הגדרות Outlook וקובצי PST (ולבחירה OST) של המשתמש עם robocopy, ומוסיף הוראות שחזור. |
| [`Set-OutlookRegistryFixes.ps1`](outlook/Set-OutlookRegistryFixes.ps1) | תיקוני Outlook לכל גרסה: ביטול `winmail.dat` ‏(TNEF), חלון מאפייני GAL הקלאסי, יותר חשבונות Exchange בפרופיל, עם גיבוי ‎`.reg`‎ ו-`-Revert`. |
| [`Remove-OfficeMsiPatch.ps1`](outlook/Remove-OfficeMsiPatch.ps1) | מסיר עדכון Office בודד מסוג MSI (ברירת מחדל: העדכון שגרם ל-Outlook 2010 לעלות במצב בטוח). |

#### רשת: [`network/`](network)

| סקריפט | מה הוא עושה |
|---|---|
| [`Add-FirewallPortRule.ps1`](network/Add-FirewallPortRule.ps1) | חוקי חומת אש מתבניות (SQL Server, ‏SSAS, ‏RDP, פינג) או פורטים לבחירה, בלי כפילויות, מוגבלים לפרופיל ולמקור. |
| [`Export-FirewallConfig.ps1`](network/Export-FirewallConfig.ps1) | מייצא את מדיניות חומת האש (‎`.wfw`‎) ו-CSV של כל החוקים; ייבוא או איפוס עם גיבוי אוטומטי קודם. |
| [`Set-DnsServers.ps1`](network/Set-DnsServers.ps1) | מגדיר שרתי DNS קבועים או חזרה ל-DHCP, ואז מנקה ורושם מחדש ב-DNS. |
| [`Repair-TimeSync.ps1`](network/Repair-TimeSync.ps1) | מתקן סנכרון שעון: היררכיית הדומיין או שרתי NTP ידניים, גיבוי ההגדרות וסנכרון כפוי. |
| [`Connect-NetworkDrives.ps1`](network/Connect-NetworkDrives.ps1) | ממפה כוננים מקובץ CSV, באופן קבוע, עם הרשאה שנשאלת בזמן ריצה. בלי סיסמאות בקבצים. |

#### עמדות קצה: [`endpoint/`](endpoint)

| סקריפט | מה הוא עושה |
|---|---|
| [`Get-EndpointInfo.ps1`](endpoint/Get-EndpointInfo.ps1) | דוח תמיכה בקובץ אחד: משתמש וקבוצות, רשת, מערכת הפעלה, מספר סידורי / Service Tag, דיסקים, כרטיס מסך, תוכנות מותקנות. |
| [`Get-LocalAdmins.ps1`](endpoint/Get-LocalAdmins.ps1) | ביקורת חברי קבוצת Administrators המקומית במחשב אחד או רבים (לפי SID, בלי תלות בשפה) ל-CSV. |
| [`Clear-PrintSpooler.ps1`](endpoint/Clear-PrintSpooler.ps1) | מנקה עבודות הדפסה תקועות, מקומית או מרחוק. |
| [`New-ShadowCopy.ps1`](endpoint/New-ShadowCopy.ps1) | יוצר Shadow Copy ‏("גרסאות קודמות") ולבחירה מגדיר את גודל האחסון שלהן. |
| [`Repair-RdpClientLicenseStore.ps1`](endpoint/Repair-RdpClientLicenseStore.ps1) | מתקן את שגיאת "licensing protocol" של לקוח RDP אצל משתמשים רגילים, עם גיבוי ושחזור של ההרשאות. |
| [`audio/Get-AudioDiagnostics.ps1`](endpoint/audio/Get-AudioDiagnostics.ps1) | אבחון מעמיק לקריאה בלבד של שמע קטוע: פורמטים, שרשרת APO, דרייברים, חשמל, מדידת DPC חיה, יומני אירועים. |
| [`audio/Repair-AudioStutter.ps1`](endpoint/audio/Repair-AudioStutter.ps1) | דוח / `-Apply` / `-Rollback` לתיקון קיטועים של Nahimic, ‏Fast Startup ומינימום מעבד בסוללה. |
| [`audio/Test-AudioFix.ps1`](endpoint/audio/Test-AudioFix.ps1) | בדיקת PASS / FAIL אחרי התיקון. |

#### Active Directory: ‏[`ad/`](ad)

| סקריפט | מה הוא עושה |
|---|---|
| [`Move-StaleComputers.ps1`](ad/Move-StaleComputers.ps1) | מדווח על מחשבים שלא התחברו N ימים; לבחירה משבית אותם (עם חותמת בתיאור) ומעביר ל-OU. |

## ארכיטקטורה

![Architecture](docs/showcase/architecture.png)

‏המפעיל רץ בהרשאות רגילות. הוא פותח named pipe בשם אקראי, מפעיל את שלב השרת כמנהל, ומקבל ממנו פורט ו**קוד חד-פעמי**. ‏Edge נפתח במצב אפליקציה, עם פרופיל משלו ובהרשאות רגילות, בכתובת שיש בה רק את הקוד. הממשק מחליף אותו בטוקן; הקוד פג אחרי 60 שניות, ושימוש שני בו סוגר את השרת. כך הטוקן לא מופיע בכתובת או בשורת פקודה. השרת הוא `HttpListener` של PowerShell שמאזין רק ל-`127.0.0.1`: הוא מגיש את ממשק ה-React הבנוי מ-`web/` ו-API קטן ב-JSON. כל בקשה צריכה את הטוקן ו-Header של `Host` שהוא בדיוק `127.0.0.1:<port>` (הגנה מ-DNS rebinding), וכל תשובה נושאת Content-Security-Policy. דוחות נפתחים דרך ה-pipe, בהרשאות רגילות. ‏`modules/Toolkit.Core.psm1` מאתר את הכלי ב-`catalog.json`, מריץ את הסקריפט מקומית או שולח את אותו קובץ ליעד עם `Invoke-Command -FilePath` דרך WinRM, ממיר את הפלט לשורות, כותב ליומן ומייצא ל-CSV או HTML. כלי Microsoft 365 נפתחים בחלון קונסולה נפרד, כי ההתחברות שם אינטראקטיבית. מודל האיומים והמגבלות הידועות נמצאים ב-[SECURITY.md](SECURITY.md).

### זרימה

<div dir="ltr">

```mermaid
sequenceDiagram
    participant L as Start-Toolkit.ps1<br/>launcher (normal rights)
    participant U as Edge app window (normal rights)
    participant S as Start-Toolkit.ps1 -Serve<br/>HttpListener 127.0.0.1 (admin)
    participant C as Toolkit.Core.psm1
    participant T as Target PC / DC
    L->>S: start elevated, name of a private pipe
    S-->>L: port + one-time code, through the pipe
    L->>U: open 127.0.0.1:port/#c=code
    U->>S: POST /api/session (code, once, within 60 s)
    S-->>U: session token
    U->>S: POST /api/run + X-Tk-Token
    S->>S: check Host + token
    S->>C: Start-TkTool (catalog entry, params)
    alt runOn = local
        C->>C: run the tool script
    else runOn = target / dc
        C->>T: Invoke-Command -FilePath (WinRM)
        T-->>C: objects
    end
    C->>C: ConvertTo-TkTable, Write-TkLog (no result content)
    U->>S: GET /api/job (poll)
    S-->>U: rows, status codes, OK / PARTIAL / FAILED
```

</div>

## פרמטרים טכניים

| פרמטר | ערך |
|---|---|
| כלי האפליקציה | 67 רשומות ב-`app/catalog.json`, ב-11 קטגוריות |
| רמות סיכון | 39 `read` · ‏23 `change` · ‏5 `sensitive` |
| איפה הכלים רצים | 44 על יעד נבחר · 10 על ה-Domain Controller · 7 מקומית · 6 בקונסולה נפרדת (Microsoft 365) |
| כלים עם פרמטרים / פעולות המשך | 30 עם `params` · ‏24 עם `actions` |
| סקריפטים עצמאיים | 27 (‏26 ‏`.ps1` ו-1 ‏`.sql`) ב-7 תיקיות, 3,750 שורות |
| קוד PowerShell של האפליקציה | `Start-Toolkit.ps1` ‏449 שורות · `Start-Classic.ps1` ‏272 · `Toolkit.Core.psm1` ‏614 · סקריפטי הכלים 1,525 |
| API מקומי | `HttpListener` על `127.0.0.1:<פורט אקראי>` · ‏15 נקודות קצה (`bootstrap`, `config`, `cred`, `export`, `forget`, `health`, `job`, `notify`, `open`, `ping`, `prefs`, `quit`, `run`, `session`, `stop`) |
| אימות בקשות | קוד חד-פעמי (60 שניות, שימוש אחד) שמוחלף בטוקן אקראי (`X-Tk-Token`), ובדיקה מדויקת של `Host` |
| כיבוי עצמי | השרת נסגר 180 שניות אחרי ה-ping האחרון, ורק אם אף כלי לא רץ |
| הרצה מרחוק | ‏WinRM / ‏`Invoke-Command -FilePath`; כל סקריפט כלי עצמאי (`param([hashtable]$P)`) |
| ממשק | React 19.3, ‏Vite 8.3, ‏GSAP 3.15, ‏Lenis, ‏Motion; באנדל בנוי של כ-472KB ‏JS וכ-29KB ‏CSS; גופני IBM Plex Sans Hebrew / Mono מקומיים |
| ממשק חלופי | חלון WPF ‏(`Run-Classic.cmd`, ‏`ui/MainWindow.xaml`) על אותו קטלוג |
| סביבת ריצה | Windows PowerShell 5.1 · ‏Windows 10 / 11 / Server · ‏Edge במצב אפליקציה |
| קידוד | UTF-8 עם BOM (חובה לעברית ב-Windows PowerShell 5.1) |
| מודולים אופציונליים | `ExchangeOnlineManagement`, ‏`Microsoft.Graph.Authentication`, ‏`ImportExcel`, ‏`ActiveDirectory` ‏(RSAT) |
| בדיקות | 491 בדיקות Pester (ליבה, שרת, קטלוג, התקנה, כלי שינוי) · ‏PSScriptAnalyzer עם [חריגים מתועדים](PSScriptAnalyzerSettings.psd1) · בדיקת בניית הממשק · התקנה והסרה אמיתיות. הכול ב-GitHub Actions, על Windows |
| QA | `qa/QA.ps1` מריץ את כלי הקריאה על המחשב המקומי ושומר ל-`qa/qa-results.json`; לעולם לא מריץ כלי שמשנה משהו |
| דף התיעוד | `docs/index.html` נבנה על ידי `docs/build_page.py` מתוך `catalog.json` ומה-`.SYNOPSIS` של הסקריפטים |

## החלטות הנדסיות

| ההחלטה | למה | המחיר |
|---|---|---|
| **ממשק Web מקומי על `HttpListener` ב-loopback, לא שירות מתארח** | בלי סוכן ובלי פורט פתוח לרשת. הטוקן ובדיקת ה-`Host` חוסמים דפים מקומיים אחרים ו-DNS rebinding. | רץ על כל מחשב מנהל בנפרד; אין קונסולה משותפת לכמה משתמשים. |
| **קוד חד-פעמי דרך named pipe, לא טוקן בכתובת** | תהליכים אחרים יכולים לראות שורות פקודה; קוד שכבר נוצל לא שווה כלום. | אם החלון אבד, מפעילים מחדש. |
| **התקנה ל-Program Files, נתונים ב-ProgramData** | משתמש רגיל לא צריך להיות מסוגל לשנות קוד שרץ כמנהל. | יש מתקין ושלב שדרוג. בהרצה בלי התקנה מוצגת אזהרה. |
| **השרת רץ כמנהל, הדפדפן לא** | הכלים צריכים הרשאות מנהל; הדפדפן שמציג אותם לא. | שני תהליכים ובקשת UAC בכל הפעלה. |
| **סקריפטי כלים עצמאיים שנשלחים עם `Invoke-Command -FilePath`** | אותו קובץ עובד מקומית ומרחוק ב-WinRM, בלי להתקין כלום ביעד. | אין dot-source לפונקציות משותפות, ולכן יש קוד שחוזר בין כלים. צריך WinRM פעיל בתחנות. |
| **ממשק שנבנה מקטלוג, עם רמת סיכון לכל כלי** | כלי חדש הוא סקריפט ורשומה אחת ב-`catalog.json`; כללי האישור נגזרים מרמת הסיכון ולא מכל כלי בנפרד. | הסיכון מוצהר ידנית, כך שתיוג שגוי נתפס רק בסקירה. |
| **שינוי שם, השבתה, העברה; לא מחיקה** | כל תיקון אפשר להחזיר ידנית. | תיקיות ששמן שונה וחשבונות מושבתים דורשים ניקוי מדי פעם. |
| **ביומן נרשמים פרטי ההרצה, לא התוצאות** | יומן ביקורת מלא בלי לשמור סיסמאות, מפתחות או מידע אישי. | אי אפשר לשחזר תוצאות ישנות מהיומן. |

## איך מריצים

### האפליקציה

**התקנה (מומלץ)**

1. מורידים את `IT-Toolkit-1.0.1.zip` מ-[Releases](https://github.com/galasulin/it-admin-toolkit/releases) ומחלצים. כדי לבדוק את הקובץ, משווים את `Get-FileHash .\IT-Toolkit-1.0.1.zip` ל-`IT-Toolkit-1.0.1.zip.sha256`.
2. לחיצה כפולה על `Install.cmd` ואישור UAC. התוכנה נכנסת ל-`C:\Program Files\IT-Toolkit`, וההגדרות, הלוגים והדוחות ל-`C:\ProgramData\IT-Toolkit`.
3. פותחים את **IT Toolkit** מתפריט התחל. בפעם הראשונה נפתחת הגדרה בשלושה שלבים: ארגון, שרתים וגיבויים.

לשדרוג מריצים את `Install.cmd` מ-ZIP חדש יותר. מסירים מ"אפליקציות מותקנות"; ההגדרות והדוחות נשארים, אלא אם מקלידים `DELETE`.

**בלי התקנה:** לחיצה כפולה על `Run.cmd` בתיקייה שחולצה (בריפו הזה: `app/Run.cmd`). הכול נשאר באותה תיקייה, והאפליקציה מזהירה שקבצים שהמשתמש שלך יכול לשנות ירוצו כמנהל. אם משהו לא נפתח, `Run-Classic.cmd` פותח את חלון ה-WPF עם אותם כלים.

מסך ההגדרות כותב את `config.json`. אפשר גם לערוך אותו ביד:

| שדה ב-`config.json` | מה זה |
|---|---|
| `OrgName` | שם שיופיע בכותרת |
| `DomainController` | שם ה-DC. כלי ה-AD רצים עליו, כך שלא צריך RSAT במחשב שלך |
| `Servers` | רשימת שרתים. ב-`SqlInstances` כותבים `.` ל-Default Instance או `.\NAME` ל-Named Instance. ב-`SqlDatabases` כותבים את המסדים שחובה לגבות |
| `Targets` | מחשבים נוספים ברשימת היעדים |
| `BackupFolders` | תיקיות שיתוף עם קובצי גיבוי. צ'קליסט הבוקר בודק שיש בהן קובץ חדש מ-`MaxAgeHours` |
| `StandardApps` | מזהי winget לתוכנות של כל מחשב חדש |
| `VirusTotalApiKey` | מפתח חינמי לכלי VirusTotal |
| `DiskWarnPercent` / `DiskCriticalPercent` | ספים של מקום פנוי |
| `SqlFullBackupMaxHours` | כמה שעות מותר בלי גיבוי Full/Diff |

**יעדים מרוחקים** צריכים WinRM: בשרתים הוא בדרך כלל פעיל; בתחנות מפעילים ב-GPO את *Allow remote server management through WinRM* ופותחים בחומת האש את החוק `Windows Remote Management (HTTP-In)`, או מריצים `Enable-PSRemoting -Force` על מחשב בודד.

**הוספת כלי:** כותבים `tools\<תיקייה>\<Name>.ps1` שמתחיל ב-`param([hashtable]$P = @{})` ומחזיר אובייקטים (עמודת `Status` עם קוד כמו `ok`, ‏`warn` או `crit` צובעת את השורות ומתורגמת לבד; טקסט כותבים `T 'עברית' 'English'`), שומרים אותו עצמאי, מוסיפים רשומה ב-`catalog.json` בשתי השפות, ושומרים ב-UTF-8 עם BOM.

**שינוי בממשק:** צריך Node.js. בתיקייה `app/ui-src` מריצים `npm ci` ואז `npm run build`; התוצאה נכתבת ל-`app/web/`, וה-CI בודק שהיא תואמת למקור.

### הסקריפטים

<div dir="ltr">

```powershell
# 1. Read the help first - every script documents its parameters, requirements and risks
Get-Help .\sql\Backup-SqlDatabases.ps1 -Full

# 2. Allow local scripts for this session only (no machine-wide change)
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force

# 3. Preview, then run
.\windows-update\Reset-WindowsUpdate.ps1 -WhatIf
.\windows-update\Reset-WindowsUpdate.ps1
```

</div>

- הסקריפטים שמורים ב-**UTF-8 עם BOM**, כך ש-Windows PowerShell 5.1 קורא אותם נכון.
- רוב הסקריפטים שמשנים את המערכת דורשים PowerShell **כמנהל** (מצוין ב-‎`.NOTES`‎ של כל סקריפט).
- מודולים אופציונליים: ‏`ExchangeOnlineManagement`, ‏`ImportExcel`, ‏`ActiveDirectory` ‏(RSAT).
- ערכים בסוגריים משולשים כמו ‎`<FILE_SERVER>`‎, ‏‎`<ADMIN_UPN>`‎ או ‎`<TENANT_ID_GUID>`‎ הם מצייני מקום. מחליפים אותם בערכים שלכם.

## בטיחות

הסקריפטים משנים שרתים, שירותים, רישום, חומת אש וגיבויים. הם נבנו בזהירות: `-WhatIf` ו-`-Confirm` בכל מקום שיש שינוי, הרצת ניסיון כברירת מחדל לכל מה שמוחק, גיבוי (‎`.reg`‎, ‏‎`.wfw`‎, הרשאות) לפני שינוי, ומתג החזרה כשאפשר. ועדיין, הם מסופקים **כמות שהם (AS IS)**. בודקים קודם בסביבת ניסוי או על מחשב אחד, קוראים את ה-help ושומרים גיבויים.

## טכנולוגיות

PowerShell 5.1 · Windows 10 / 11 / Server · SQL Server ‏(T-SQL, System.Data.SqlClient) · Exchange Online PowerShell · Microsoft Graph · ImportExcel · Active Directory · NetSecurity / DnsClient · DISM · robocopy · WMI / CIM · WinRM · React · Vite · WPF

## התפקיד שלי

אני מנהל ה-IT של רשת מכוני פיזיותרפיה עם כמה סניפים. כתבתי את הסקריפטים האלה לתקלות אמיתיות ולמשימות חוזרות (גיבויי שרתים, ניהול Microsoft 365, עדכונים תקועים, בעיות Outlook, רשת בסניפים ועבודת helpdesk), ובהמשך ניקיתי, הכללתי ותיעדתי אותם לפרסום. חלק מהחדשים נכתבו יחד עם עוזר קוד מבוסס AI בהכוונה שלי, ונבדקו על ידי.

## סטטוס

בשימוש ובתחזוקה. Issues ו-Pull Requests יתקבלו בברכה.

## מבנה הריפו

<div dir="ltr">

```
.
├── app/                       # local web app
│   ├── Install.cmd / Uninstall.cmd
│   ├── Run.cmd / Run-Classic.cmd  # portable
│   ├── VERSION                # the only place with the version number
│   ├── Start-Toolkit.ps1      # launcher + loopback HTTP server
│   ├── Start-Classic.ps1      # WPF fallback window
│   ├── Run-DailyReport.ps1    # morning report without a window
│   ├── catalog.json           # 67 tools: names in he/en, category, risk, runOn, params
│   ├── config.example.json
│   ├── modules/Toolkit.Core.psm1
│   ├── tools/                 # ad, fixes, m365, network, printers, security,
│   │                          # sensitive, servers, setup, workstation
│   ├── web/                   # built UI (what actually runs)
│   ├── ui-src/                # React source (Vite)
│   ├── ui/MainWindow.xaml
│   ├── tests/                 # Pester: core, server, catalog, install, change tools
│   └── qa/                    # analysis, read-only QA, release ZIP, install test
├── sql/  m365/  windows-update/  outlook/  network/  endpoint/  ad/   # 27 scripts
├── docs/                      # GitHub Pages: index.html, build_page.py, screenshots/
├── .github/workflows/ci.yml   # analysis, tests, UI build, install
├── CHANGELOG.md / SECURITY.md
├── LICENSE                    # MIT
├── THIRD-PARTY-NOTICES.txt    # licences of the bundled UI libraries and fonts
└── README.md / README.he.md
```

</div>

## פרטיות והיקף

כל מה שקשור לסביבה מסוימת הוסר לפני הפרסום: שמות שרתים ומחשבים, דומיינים, שמות משתמשים, תיבות דואר, תיקיות משותפות, כתובות IP, מזהי tenant ואפליקציות, והרשאות גישה. כולם הפכו לפרמטרים או למצייני מקום ניטרליים (‎`contoso.local`‎, ‏‎`<SQL_SERVER>`‎, ‏‎`\\<FILE_SERVER>\<SHARE>`‎). לא נכללים נתוני ארגון אמיתיים, לוגים או קובצי ייצוא, וה-‎`.gitignore`‎ משאיר את פלט הסקריפטים (`logs/`, ‏`exports/`, ‏CSV/XLSX) ואת `config.json` מחוץ לריפו. הצילומים מנתוני דמו.

## רישיון

‏MIT, בקובץ [`LICENSE`](LICENSE). הספריות והגופנים שבתוך הממשק נשארים ברישיון שלהם, והוא מופיע ב-[`THIRD-PARTY-NOTICES.txt`](THIRD-PARTY-NOTICES.txt). הקבצים ב-`app/ui-src/src/bits` ‏(React Bits) נשארים תחת [הרישיון שלהם](app/ui-src/src/bits/LICENSE.md), ולא תחת רישיון ה-MIT של הריפו.

</div>

---

<div align="center"><b>Built by <a href="https://github.com/galasulin">Gal Asulin</a>, IT Manager</b></div>
