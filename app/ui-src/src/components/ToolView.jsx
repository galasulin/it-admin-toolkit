import { useState } from 'react';
import ShinyText from '../bits/ShinyText.jsx';
import ResultsTable from './ResultsTable.jsx';
import { count, riskLabel, runClass, runLabel, runOnLabel, useLang } from '../i18n.jsx';

function hintFor(errors, T) {
  const e = errors.join(' ');
  if (/WinRM|WS-Management|cannot connect|לא ניתן להתחבר/i.test(e)) return T('היעד לא מקבל פקודות מרחוק. "בדוק חיבור" למעלה מראה מה חוסם.', 'The target does not accept remote commands. "Test connection" above shows what blocks it.');
  if (/Access is denied|הגישה נדחתה/i.test(e)) return T('אין הרשאה ביעד. בכפתור "הרשאות" אפשר להריץ עם משתמש אחר.', 'No permission on the target. Use "Run as" to run with another user.');
  if (/ActiveDirectory/i.test(e)) return T('מודול ActiveDirectory לא נמצא. כדאי לבדוק שהשרת שהוגדר הוא באמת בקר דומיין.', 'The ActiveDirectory module was not found. Check that the server in the settings really is a domain controller.');
  if (/SqlClient|SQL Server|network-related/i.test(e)) return T('אין חיבור ל-SQL. כדאי לבדוק את מופעי ה-SQL של השרת בהגדרות (למשל .\\SQLEXPRESS).', 'No connection to SQL. Check the SQL instances of the server in the settings (for example .\\SQLEXPRESS).');
  if (/ExchangeOnlineManagement|Microsoft\.Graph/i.test(e)) return T('חסר מודול של Office 365. מסך "בדיקת מערכת" מראה איך להתקין.', 'An Office 365 module is missing. "System check" shows how to install it.');
  return '';
}

const time = ms => new Date(ms).toLocaleTimeString('he-IL', { hour: '2-digit', minute: '2-digit' });

export default function ToolView({ tool, boot, target, run, initial, fav, onFav, onRun, onStop, onExport, onSettings }) {
  const { T, lang } = useLang();
  const params = tool.params || [];
  const [vals, setVals] = useState(() => {
    const v = {};
    params.forEach(p => { v[p.name] = initial ? initial[p.name] : p.type === 'credential' ? { user: '', password: '' } : String(p.default ?? ''); });
    return v;
  });
  const set = (n, x) => setVals(v => ({ ...v, [n]: x }));

  const running = run && run.state === 'running';
  const res = run && run.result;
  const noDc = tool.runOn === 'dc' && !boot.dc;
  const missing = noDc || params.some(p => p.required && (p.type === 'credential' ? !vals[p.name]?.user : !String(vals[p.name] ?? '').trim()));
  const runText = tool.risk === 'change' ? T('הרץ…', 'Run…') : tool.risk === 'sensitive' ? T('הצג…', 'Show…') : T('הרץ', 'Run');
  const effTarget = tool.runOn === 'dc' ? boot.dc : tool.runOn === 'target' ? (target || 'localhost') : 'localhost';
  const hint = res ? hintFor(res.errors, T) : '';

  return (
    <div>
      <div className="tool-head">
        <div className="crumb">{boot.categories.find(c => c.id === tool.category)[lang]}</div>
        <div className="title-row">
          <h1 className="tool-title">{tool.title[lang]}</h1>
          <button className="star" aria-pressed={fav} onClick={onFav} aria-label={T('מועדף', 'Favourite')} title={fav ? T('להוציא מהמועדפים', 'Remove from favourites') : T('להוסיף למועדפים', 'Add to favourites')}>
            <svg width="20" height="20" viewBox="0 0 20 20" aria-hidden="true"><path d="m10 2.6 2.3 4.7 5.1.7-3.7 3.6.9 5.1-4.6-2.4-4.6 2.4.9-5.1L2.6 8l5.1-.7z" fill={fav ? 'currentColor' : 'none'} stroke="currentColor" strokeWidth="1.4" strokeLinejoin="round" /></svg>
          </button>
        </div>
        <p className="tool-desc">{tool.desc[lang]}</p>
        <div className="badges">
          <span className="badge" data-r={tool.risk}>{riskLabel(tool.risk, T)}</span>
          <span className="badge">{runOnLabel(tool, target || 'localhost', boot.dc, T)}</span>
        </div>
      </div>

      <form className="panel run-panel" onSubmit={e => { e.preventDefault(); if (!running && !missing) onRun(tool, vals); }}>
        {params.length > 0 && (
          <div className="params">
            {params.map(p => p.type === 'credential' ? (
              <fieldset className="field cred" key={p.name}>
                <legend>{p.label[lang]}</legend>
                <input className="input ltr" placeholder="DOMAIN\user" aria-label={T('משתמש', 'User')} autoComplete="off" value={vals[p.name]?.user || ''} onChange={e => set(p.name, { ...vals[p.name], user: e.target.value })} />
                <input className="input ltr" type="password" placeholder={T('סיסמה', 'Password')} aria-label={T('סיסמה', 'Password')} autoComplete="off" value={vals[p.name]?.password || ''} onChange={e => set(p.name, { ...vals[p.name], password: e.target.value })} />
              </fieldset>
            ) : p.type === 'yesno' ? (
              <fieldset className="field" key={p.name}>
                <legend>{p.label[lang]}</legend>
                <div className="seg">
                  {[['yes', T('כן', 'Yes')], ['no', T('לא', 'No')]].map(([o, l]) => <button type="button" key={o} aria-pressed={vals[p.name] === o} onClick={() => set(p.name, o)}>{l}</button>)}
                </div>
              </fieldset>
            ) : (
              <div className="field" key={p.name}>
                <label htmlFor={`p-${p.name}`}>{p.label[lang]}{p.required && <span className="req" aria-hidden="true"> *</span>}</label>
                <input id={`p-${p.name}`} className={`input ${p.ltr ? 'ltr' : ''}`} inputMode={p.type === 'number' ? 'numeric' : undefined} pattern={p.type === 'number' ? '[0-9]{1,6}' : undefined}
                       title={p.type === 'number' ? T('מספר שלם', 'A whole number') : undefined} spellCheck={false} autoComplete="off" value={vals[p.name] ?? ''} onChange={e => set(p.name, e.target.value)} required={p.required} />
              </div>
            ))}
          </div>
        )}
        <div className="run-row">
          {!running ? (
            <button type="submit" className={`btn lg ${tool.risk === 'change' ? 'warnb' : tool.risk === 'sensitive' ? 'sensb' : 'primary'}`} disabled={missing}>{runText}</button>
          ) : (
            <button type="button" className="btn lg" onClick={() => onStop(tool)}>{T('עצור', 'Stop')}</button>
          )}
          <span className="run-meta">
            {running ? <ShinyText text={T(`רץ על ${run.target} · ${count(run.seconds || 0, 'שנייה אחת', 'שניות')}`, `Running on ${run.target} · ${count(run.seconds || 0, '1 second', 'seconds')}`)} color="var(--muted)" shineColor="#2457d6" speed={1.6} /> :
              noDc ? <>{T('הכלי הזה צריך בקר דומיין.', 'This tool needs a domain controller.')} <button type="button" className="linkb" onClick={onSettings}>{T('להגדרות', 'Open settings')}</button></> :
                res ? T(`הסתיים ב-${time(run.ended)} · ${count(res.seconds, 'שנייה אחת', 'שניות')} · ${count(res.data.length, 'שורה אחת', 'שורות')}`, `Finished at ${time(run.ended)} · ${count(res.seconds, '1 second', 'seconds')} · ${count(res.data.length, '1 row', 'rows')}`) : <>{T('יעד: ', 'Target: ')}<bdi className="mono">{effTarget}</bdi></>}
          </span>
        </div>
        {running && <div className="bar" role="progressbar" aria-label={T('הכלי רץ', 'The tool is running')}><i /></div>}
      </form>

      {run?.expired && !res && <div className="panel results empty" role="status">{T('התוצאה הרגישה נמחקה מהזיכרון אחרי חמש דקות. אפשר להריץ שוב.', 'The sensitive result was removed from memory after five minutes. You can run the tool again.')}</div>}
      {res && (
        <section className="panel results" aria-label={T('תוצאות', 'Results')}>
          <div className="res-bar first">
            <h2 className="res-title">{T('תוצאות', 'Results')}</h2>
            <span className="st" data-c={runClass(res.status)}>{runLabel(res.status, lang)}</span>
            <bdi className="res-sub mono">{run.target}</bdi>
            <span className="grow" />
            {res.saved && <button className="btn ghost" onClick={() => onExport(tool, run, 'open')}>{T('פתח את הדוח שנשמר', 'Open the saved report')}</button>}
            <button className="btn" disabled={!res.data.length} onClick={() => onExport(tool, run, 'html')}>{T('דוח HTML', 'HTML report')}</button>
            <button className="btn" disabled={!res.data.length} onClick={() => onExport(tool, run, 'csv')}>{T('אקסל', 'Excel')}</button>
            <button className="btn" disabled={!res.data.length} onClick={() => onExport(tool, run, 'copy')}>{T('העתק', 'Copy')}</button>
          </div>
          {res.status === 'PARTIAL' && <div className="note" role="status">{T('חלק מהבדיקה או מהפעולה נכשל. מה שמופיע בטבלה הוא מה שכן הצליח, יחד עם השורות שנכשלו.', 'Part of the check or action failed. The table shows what worked together with the rows that failed.')}</div>}
          {(res.errors.length > 0 || res.status === 'FAILED') && (
            <div className="errors" role="alert">
              {res.errors.length === 0 && <div>{T('הפעולה נכשלה. הפרטים בטבלה.', 'The action failed. See the table for details.')}</div>}
              {res.errors.slice(0, 4).map((e, i) => <div key={i} dir="auto">{e}</div>)}
              {res.errors.length > 4 && <div>{T(`ועוד ${res.errors.length - 4} שגיאות. כולן בלוג.`, `And ${res.errors.length - 4} more errors. All of them are in the log.`)}</div>}
              {hint && <div className="tip">{hint}</div>}
            </div>
          )}
          {res.lang && res.lang !== lang && res.data.length > 0 && <div className="note">{T('התוצאה הופקה באנגלית. הרצה חוזרת תציג אותה בעברית.', 'This result was produced in Hebrew. Run the tool again to see it in English.')}</div>}
          {res.data.length > 0 ? <ResultsTable key={run.id} result={res} runKey={run.id} /> : !res.errors.length && res.status !== 'FAILED' && <div className="empty">{res.status === 'STOPPED' ? T('ההרצה נעצרה לפני שהגיעה תוצאה', 'The run was stopped before there was a result') : T('הכלי סיים ולא מצא מה להציג', 'The tool finished and found nothing to show')}</div>}
        </section>
      )}
    </div>
  );
}
