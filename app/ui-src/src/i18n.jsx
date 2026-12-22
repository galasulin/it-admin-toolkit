// שפת הממשק. כל טקסט כתוב במקום שבו הוא מופיע: T('עברית', 'English'), כמו בכלים עצמם.
import { createContext, useContext } from 'react';

export const LangContext = createContext('he');

export const textFor = lang => (he, en) => (lang === 'en' ? en : he);

export function useLang() {
  const lang = useContext(LangContext);
  return { lang, T: textFor(lang), dir: lang === 'en' ? 'ltr' : 'rtl' };
}

// ברירת מחדל בהפעלה הראשונה: עברית, אם היא אחת משפות המחשב
export const defaultLang = () => ((navigator.languages || [navigator.language]).some(l => /^(he|iw)/i.test(l)) ? 'he' : 'en');

// אותם קודים ואותן תוויות כמו ב-Toolkit.Core.psm1 (יש בדיקה שמשווה ביניהם)
export const STATUS = {
  crit: ['crit', 'קריטי', 'Critical'],
  failed: ['crit', 'נכשל', 'Failed'],
  error: ['crit', 'שגיאה', 'Error'],
  unreachable: ['crit', 'אין חיבור', 'Unreachable'],
  warn: ['warn', 'אזהרה', 'Warning'],
  check: ['warn', 'לבדוק', 'Review'],
  ok: ['ok', 'תקין', 'OK'],
  done: ['ok', 'בוצע', 'Done'],
  skipped: ['', 'דולג', 'Skipped'],
  disabled: ['', 'מושבת', 'Disabled'],
  na: ['', 'לא נדרש', 'Not required']
};
export const statusClass = code => (STATUS[code] ? STATUS[code][0] : '');
export const statusLabel = (code, lang) => (STATUS[code] ? STATUS[code][lang === 'en' ? 2 : 1] : code);

export const RUN = {
  OK: ['ok', 'הצליח', 'Succeeded'],
  PARTIAL: ['warn', 'חלקי', 'Partial'],
  FAILED: ['crit', 'נכשל', 'Failed'],
  STOPPED: ['', 'נעצר', 'Stopped']
};
export const runClass = s => (RUN[s] ? RUN[s][0] : '');
export const runLabel = (s, lang) => (RUN[s] ? RUN[s][lang === 'en' ? 2 : 1] : s);

export const riskLabel = (risk, T) => ({
  read: T('קריאה בלבד', 'Read only'),
  change: T('מבצע שינוי', 'Makes a change'),
  sensitive: T('מידע רגיש', 'Sensitive data')
})[risk];

// ריבוי: count(1, 'שרת אחד', 'שרתים') => 'שרת אחד', count(3, ...) => '3 שרתים'
export const count = (n, one, many) => (n === 1 ? one : `${n} ${many}`);

export function runOnLabel(tool, target, dc, T) {
  switch (tool.runOn) {
    case 'dc': return dc ? T(`רץ על בקר הדומיין ${dc}`, `Runs on the domain controller ${dc}`) : T('רץ על בקר הדומיין (עוד לא הוגדר)', 'Runs on the domain controller (not set yet)');
    case 'local': return T('רץ מהמחשב שלך', 'Runs from your computer');
    case 'console': return T('נפתח בחלון נפרד להתחברות ל-Office 365', 'Opens a separate window to sign in to Office 365');
    default: return T(`רץ על ${target}`, `Runs on ${target}`);
  }
}

export function errorText(e, T, tool) {
  const label = tool && e.field ? (tool.params || []).find(p => p.name === e.field)?.label : null;
  const f = label ? T(label.he, label.en) : e.field;
  const map = {
    unauthorized: T('החיבור לשרת המקומי פג. סוגרים את החלון ופותחים מחדש את Run.cmd.', 'The connection to the local server has expired. Close this window and open Run.cmd again.'),
    'bad-code': T('הקישור הזה כבר נוצל או פג. סוגרים את החלון ופותחים מחדש את Run.cmd.', 'This link was already used or has expired. Close this window and open Run.cmd again.'),
    'code-reused': T('הקישור נוצל פעמיים ולכן הכלי נסגר. פותחים מחדש את Run.cmd.', 'The link was used twice, so the toolkit closed. Open Run.cmd again.'),
    offline: T('השרת המקומי לא עונה. ייתכן שהכלי נסגר. פותחים מחדש את Run.cmd.', 'The local server is not answering. The toolkit may have closed. Open Run.cmd again.'),
    'missing-param': T(`חסר ערך בשדה "${f}"`, `"${f}" needs a value`),
    'bad-param': T(`הערך בשדה "${f}" לא תקין`, `The value of "${f}" is not valid`),
    'bad-number': T(`בשדה "${f}" צריך מספר שלם`, `"${f}" must be a whole number`),
    'bad-target': T('שם היעד לא תקין. מותר שם מחשב או כתובת, בלי רווחים.', 'The target name is not valid. Use a computer name or address without spaces.'),
    'no-dc': T('עוד לא הוגדר בקר דומיין. אפשר להוסיף אותו במסך ההגדרות.', 'No domain controller is set yet. Add it in Settings.'),
    'too-many': T('כבר רצים ארבעה כלים. מחכים שאחד יסתיים.', 'Four tools are already running. Wait for one to finish.'),
    'no-result': T('התוצאה כבר לא נשמרת. מריצים את הכלי שוב.', 'The result is no longer kept. Run the tool again.'),
    'needs-confirm': T('הכלי הזה צריך אישור לפני הרצה.', 'This tool needs a confirmation before it runs.'),
    'bad-path': T('אפשר לפתוח מכאן רק דוחות.', 'Only reports can be opened from here.'),
    'start-failed': T('הכלי לא הצליח להתחיל', 'The tool could not start')
  };
  const base = map[e.code] || T('השרת המקומי החזיר שגיאה', 'The local server returned an error');
  return e.detail ? `${base}: ${e.detail}` : base;
}

export const CONFIG_CODES = T => ({
  missing: T('חסר ערך', 'A value is needed'),
  'bad-name': T('שם מחשב לא תקין. מותר אותיות באנגלית, מספרים, נקודה ומקף, בלי רווחים.', 'Not a valid computer name. Use letters, numbers, dots and hyphens, without spaces.'),
  'bad-instance': T('מופע SQL לא תקין. לדוגמה: . או .\\SQLEXPRESS', 'Not a valid SQL instance. For example: . or .\\SQLEXPRESS'),
  'bad-path': T('צריך נתיב מלא. לדוגמה: \\\\SERVER\\Backup או D:\\Backup', 'A full path is needed. For example: \\\\SERVER\\Backup or D:\\Backup'),
  'bad-number': T('צריך מספר שלם וחיובי בטווח ההגיוני', 'Use a positive whole number in a sensible range'),
  'bad-app': T('מזהה winget לא תקין. לדוגמה: 7zip.7zip', 'Not a valid winget ID. For example: 7zip.7zip'),
  'bad-key': T('מפתח VirusTotal הוא 64 תווים של ספרות ואותיות a עד f', 'A VirusTotal key is 64 characters: digits and the letters a to f'),
  'crit-above-warn': T('הסף הקריטי צריך להיות נמוך מסף האזהרה', 'The critical level must be lower than the warning level')
});

// ערך מתוצאה: משפט עם עברית מוצג מימין לשמאל, ו-"41.2 GB" או "C:" בתוכו נשארים בסדר הנכון
export function Value({ children }) {
  const v = String(children ?? '');
  if (!/[\u0590-\u05FF]/.test(v)) return <bdi>{v}</bdi>;
  return <bdi dir="rtl">{v.replace(/\d[\d.,:/]* ?[A-Za-z%]+|\b[A-Z]:/g, '\u2066$&\u2069')}</bdi>;
}
