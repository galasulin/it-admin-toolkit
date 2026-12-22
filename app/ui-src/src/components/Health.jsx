import { useCallback, useEffect, useState } from 'react';
import { api } from '../api.js';
import { count, errorText, statusClass, statusLabel, useLang } from '../i18n.jsx';

function Cmd({ text }) {
  const { T } = useLang();
  const [ok, setOk] = useState(false);
  return (
    <span className="cmd"><code dir="ltr">{text}</code>
      <button className="linkb" onClick={() => navigator.clipboard.writeText(text).then(() => { setOk(true); setTimeout(() => setOk(false), 1500); }, () => {})}>{ok ? T('הועתק', 'Copied') : T('העתק', 'Copy')}</button>
    </span>
  );
}

export default function Health({ onSettings }) {
  const { T, lang } = useLang();
  const [items, setItems] = useState(null);
  const [err, setErr] = useState(null);
  const load = useCallback(() => { setItems(null); setErr(null); api('/api/health').then(r => setItems(r.items)).catch(setErr); }, []);
  useEffect(() => { load(); }, [load]);

  // שם, למה זה חשוב, ואיך מתקנים (מוצג רק כשצריך)
  const info = {
    powershell: [T('גרסת PowerShell', 'PowerShell version'), T('הכלים צריכים 5.1 ומעלה.', 'The tools need 5.1 or later.'), T('מתקינים Windows Management Framework 5.1.', 'Install Windows Management Framework 5.1.')],
    admin: [T('הרשאות מנהל', 'Administrator rights'), T('כלים שמתקנים או קוראים מידע מערכת צריכים אותן.', 'Tools that repair or read system data need them.'), T('סוגרים את החלון, פותחים שוב את Run.cmd ומאשרים את חלון ההרשאות.', 'Close this window, open Run.cmd again and approve the permission prompt.')],
    install: [T('התקנה', 'Installation'), T('התקנה מגינה על הקבצים מפני שינוי בידי משתמש רגיל.', 'Installing protects the files from changes by a standard user.'), T('הרצה ניידת. לשימוש קבוע מריצים את Install.cmd.', 'This is a portable run. For regular use, run Install.cmd.')],
    data: [T('תיקיית הנתונים', 'Data folder'), T('כאן נשמרים הגדרות, לוגים ודוחות.', 'Settings, logs and reports are kept here.'), T('אי אפשר לכתוב לתיקייה. בודקים הרשאות או מתקינים מחדש.', 'The folder is not writable. Check its permissions or install again.')],
    config: [T('הגדרות', 'Settings'), T('שרתים, בקר דומיין וספי אזהרה.', 'Servers, domain controller and warning limits.'), 'settings'],
    winrm: [T('שירות WinRM', 'WinRM service'), T('נדרש כדי להריץ כלים על המחשב הזה מרחוק, ולכלים שרצים על שרתים.', 'Needed to run tools on this computer remotely, and by tools that run on servers.'), <Cmd key="c" text="Start-Service WinRM" />],
    policy: [T('מדיניות הרצת סקריפטים', 'Script execution policy'), T('GPO יכול לחסום סקריפטים לא חתומים.', 'A GPO can block unsigned scripts.'), T('ה-GPO חוסם את הכלים. צריך לשנות אותו או לחתום על הקבצים.', 'The GPO blocks the tools. Change it, or sign the files.')],
    edge: ['Microsoft Edge', T('הממשק נפתח בחלון Edge נפרד.', 'The interface opens in its own Edge window.'), T('בלי Edge הממשק נפתח בדפדפן ברירת המחדל. זה בסדר.', 'Without Edge the interface opens in the default browser. That is fine.')],
    winget: ['winget', T('להתקנה ולעדכון של תוכנות.', 'For installing and updating software.'), T('מתקינים את App Installer מחנות Microsoft.', 'Install App Installer from the Microsoft Store.')],
    exchange: [T('מודול Exchange Online', 'Exchange Online module'), T('לכלים של תיבות דואר ורשימות תפוצה.', 'For the mailbox and distribution list tools.'), <Cmd key="c" text="Install-Module ExchangeOnlineManagement -Scope CurrentUser" />],
    graph: [T('מודול Microsoft Graph', 'Microsoft Graph module'), T('לכלים של רישיונות ו-MFA.', 'For the license and MFA tools.'), <Cmd key="c" text="Install-Module Microsoft.Graph.Authentication -Scope CurrentUser" />]
  };
  const cfg = { ok: T('תקין', 'Valid'), missing: T('עוד לא הוגדר', 'Not set yet'), example: T('עדיין הדוגמה', 'Still the example'), invalid: T('יש שדה שגוי', 'A field is wrong'), broken: T('הקובץ לא נקרא', 'The file cannot be read') };
  const open = items ? items.filter(i => i.status !== 'ok').length : 0;

  return (
    <div>
      <div className="tool-head">
        <div className="title-row"><h1 className="tool-title">{T('בדיקת מערכת', 'System check')}</h1><button className="btn" onClick={load} disabled={!items && !err}>{T('בדוק שוב', 'Check again')}</button></div>
        <p className="tool-desc" role="status">{!items ? T('בודק…', 'Checking…') : open ? T(`${count(open, 'דבר אחד', 'דברים')} כדאי לסדר. מה שלא קשור לכלים שלך אפשר להשאיר.`, `${count(open, '1 thing', 'things')} to look at. You can leave anything your tools do not need.`) : T('הכול מוכן.', 'Everything is ready.')}</p>
      </div>
      {err && <div className="errors" role="alert">{errorText(err, T)}</div>}
      {!items && !err && <div className="empty"><div className="spinner" /></div>}
      {items && (
        <ul className="panel health">
          {items.map(i => {
            const [name, why, fix] = info[i.id] || [i.id, '', ''];
            return (
              <li key={i.id}>
                <span className="st" data-c={statusClass(i.status)}>{statusLabel(i.status, lang)}</span>
                <div>
                  <b>{name}</b> <bdi className="mono soft-3">{i.id === 'config' ? cfg[i.value] || i.value : i.value}</bdi>
                  <div className="soft">{why}</div>
                  {i.status !== 'ok' && <div className="fix">{fix === 'settings' ? <button className="btn sm" onClick={onSettings}>{T('לפתיחת ההגדרות', 'Open settings')}</button> : fix}</div>}
                </div>
              </li>
            );
          })}
        </ul>
      )}
    </div>
  );
}
