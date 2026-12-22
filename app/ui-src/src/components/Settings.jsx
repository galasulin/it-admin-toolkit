import { useEffect, useRef, useState } from 'react';
import { api, runAndWait } from '../api.js';
import { count, CONFIG_CODES, errorText, statusClass, useLang } from '../i18n.jsx';

const list = v => String(v ?? '').split(/[\n,;]+/).map(x => x.trim()).filter(Boolean);
const EMPTY_SERVER = { Name: '', instances: '', databases: '', ignore: '' };

function toForm(c) {
  return {
    raw: c,
    OrgName: c.OrgName || '', DomainController: c.DomainController || '',
    Servers: (c.Servers || []).map(s => ({ src: s, Name: s.Name || '', instances: (s.SqlInstances || []).join(', '), databases: (s.SqlDatabases || []).join(', '), ignore: (s.SqlIgnoreDatabases || []).join(', ') })),
    Targets: (c.Targets || []).join(', '),
    BackupFolders: (c.BackupFolders || []).map(b => ({ src: b, Path: b.Path || '', MaxAgeHours: String(b.MaxAgeHours ?? 26) })),
    StandardApps: (c.StandardApps || []).join(', '), DefenderIgnoreThreats: (c.DefenderIgnoreThreats || []).join(', '),
    DiskWarnPercent: String(c.DiskWarnPercent ?? 20), DiskCriticalPercent: String(c.DiskCriticalPercent ?? 10), SqlFullBackupMaxHours: String(c.SqlFullBackupMaxHours ?? 26),
    VirusTotalApiKey: '', clearVtKey: false
  };
}
const n = v => (/^\d+$/.test(v.trim()) ? Number(v) : v.trim());

// שדות שהמסך לא מציג (בקובץ שנערך ביד) נשמרים דרך raw ו-src
function toConfig(f) {
  return {
    ...f.raw,
    OrgName: f.OrgName.trim(), DomainController: f.DomainController.trim(),
    Servers: f.Servers.map(s => {
      const o = { ...s.src, Name: s.Name.trim(), SqlInstances: list(s.instances), SqlDatabases: list(s.databases), SqlIgnoreDatabases: list(s.ignore) };
      for (const k of ['SqlInstances', 'SqlDatabases', 'SqlIgnoreDatabases']) if (!o[k].length) delete o[k];
      return o;
    }),
    Targets: list(f.Targets),
    BackupFolders: f.BackupFolders.map(b => ({ ...b.src, Path: b.Path.trim(), MaxAgeHours: n(b.MaxAgeHours) })),
    StandardApps: list(f.StandardApps), DefenderIgnoreThreats: list(f.DefenderIgnoreThreats),
    DiskWarnPercent: n(f.DiskWarnPercent), DiskCriticalPercent: n(f.DiskCriticalPercent), SqlFullBackupMaxHours: n(f.SqlFullBackupMaxHours),
    VirusTotalApiKey: f.VirusTotalApiKey.trim()
  };
}
const stepOf = field => (/^(OrgName|DomainController)/.test(field) ? 0 : /^(Servers|Targets)/.test(field) ? 1 : 2);

export default function Settings({ boot, onSaved, onHome, toast }) {
  const { T, lang } = useLang();
  const [view, setView] = useState(null);
  const [f, setF] = useState(null);
  const [err, setErr] = useState(null);
  const [problems, setProblems] = useState([]);
  const [saving, setSaving] = useState(false);
  const [step, setStep] = useState(0);
  const [saved, setSaved] = useState(false);
  const [tests, setTests] = useState({});
  const [wizard] = useState(boot.configState === 'missing' || boot.configState === 'example');
  const box = useRef(null);

  useEffect(() => {
    api('/api/config').then(v => {
      setView(v);
      // בהגדרה ראשונה מתחילים ריק, בלי שרתי הדוגמה
      setF(toForm(v.state === 'example' ? {} : v.config));
      setProblems((v.problems || []).filter(p => p.field));
    }).catch(setErr);
  }, []);
  useEffect(() => { if (problems.length) box.current?.querySelector('[aria-invalid="true"]')?.focus(); }, [problems, step]);

  if (err) return <div className="errors" role="alert">{errorText(err, T)}</div>;
  if (!f) return <div className="empty" role="status"><div className="spinner" /></div>;

  const codes = CONFIG_CODES(T);
  const prob = field => problems.find(p => p.field === field || p.field.replace(/\[\d+\]$/, '') === field);
  const upd = (k, v) => { setF(x => ({ ...x, [k]: v })); setProblems(ps => ps.filter(p => stepOf(p.field) !== stepOf(k) || !p.field.startsWith(k))); setSaved(false); };
  const updRow = (k, i, sub, v) => upd(k, f[k].map((r, j) => (j === i ? { ...r, [sub]: v } : r)));

  const field = (name, label, value, on, { hint, ltr = true, ph, type = 'text', field: path = name, num } = {}) => {
    const p = prob(path);
    const id = `s-${path.replace(/\W/g, '-')}`;
    const bad = p && list(value)[Number(/\[(\d+)\]$/.exec(p.field)?.[1] ?? -1)];
    return (
      <div className="field">
        <label htmlFor={id}>{label}</label>
        <input id={id} type={type} className={`input ${ltr ? 'ltr' : ''}`} value={value} placeholder={ph} inputMode={num ? 'numeric' : undefined} spellCheck={false} autoComplete="off"
               aria-invalid={p ? 'true' : undefined} aria-describedby={p ? `${id}-e` : hint ? `${id}-h` : undefined} onChange={e => on(e.target.value)} />
        {p ? <span className="ferr" id={`${id}-e`}>{bad && path !== p.field ? <><bdi className="mono">{bad}</bdi>: </> : null}{codes[p.code]}</span> : hint ? <span className="hint" id={`${id}-h`}>{hint}</span> : null}
      </div>
    );
  };

  const save = async () => {
    setSaving(true);
    try {
      // שורות ריקות לגמרי לא נשמרות ולא נחשבות שגיאה
      const clean = { ...f, Servers: f.Servers.filter(s => s.Name.trim() || s.instances.trim() || s.databases.trim()), BackupFolders: f.BackupFolders.filter(b => b.Path.trim()) };
      setF(clean);
      const v = await api('/api/config', { config: toConfig(clean), clearVtKey: clean.clearVtKey });
      setView(v); setF(toForm(v.config)); setProblems([]); setSaved(true); setTests({});
      toast(T('ההגדרות נשמרו', 'The settings were saved'));
      onSaved();
    } catch (e) {
      if (e.code === 'config-invalid') { setProblems(e.data.problems); if (wizard) setStep(stepOf(e.data.problems[0].field)); }
      else toast(errorText(e, T), 'crit');
    }
    setSaving(false);
  };

  const names = [...new Set([f.DomainController.trim(), ...f.Servers.map(s => s.Name.trim())].filter(Boolean))];
  const testAll = async () => {
    for (const name of names) {
      setTests(t => ({ ...t, [name]: { s: 'run' } }));
      try {
        const j = await runAndWait('net-winrm', name, lang);
        const i = j.codes.findIndex(c => statusClass(c) === 'crit');
        const bad = j.status !== 'OK' || i >= 0;
        const why = i >= 0 ? j.data[i].filter((_, c) => c !== j.statusCol).join(' · ') : j.errors[0];
        setTests(t => ({ ...t, [name]: { s: bad ? 'crit' : 'ok', why } }));
      } catch (e) { setTests(t => ({ ...t, [name]: { s: 'crit', why: errorText(e, T) } })); }
    }
  };
  const testing = Object.values(tests).some(t => t.s === 'run');

  const sections = [
    <section className="panel form" key="org" aria-labelledby="s1">
      <h2 id="s1">{T('הארגון', 'Organisation')}</h2>
      <div className="params">
        {field('OrgName', T('שם שיופיע בראש המסך', 'Name shown at the top of the screen'), f.OrgName, v => upd('OrgName', v), { ltr: false })}
        {field('DomainController', T('בקר דומיין', 'Domain controller'), f.DomainController, v => upd('DomainController', v), { ph: 'DC-EXAMPLE', hint: T('לכלים של משתמשים ו-AD. אפשר להשאיר ריק.', 'For the user and AD tools. You can leave it empty.') })}
      </div>
    </section>,
    <section className="panel form" key="srv" aria-labelledby="s2">
      <h2 id="s2">{T('שרתים', 'Servers')}</h2>
      <p className="soft">{T('צ\'קליסט הבוקר עובר על כל השרתים שמופיעים כאן.', 'The morning checklist goes over every server listed here.')}</p>
      {f.Servers.map((s, i) => (
        <fieldset className="rowbox" key={i}>
          <legend>{s.Name || T(`שרת ${i + 1}`, `Server ${i + 1}`)}</legend>
          <div className="params">
            {field('Name', T('שם השרת', 'Server name'), s.Name, v => updRow('Servers', i, 'Name', v), { field: `Servers[${i}].Name`, ph: 'SRV01' })}
            {field('inst', T('מופעי SQL (אם יש)', 'SQL instances (if any)'), s.instances, v => updRow('Servers', i, 'instances', v), { field: `Servers[${i}].SqlInstances`, ph: '., .\\SQLEXPRESS' })}
            {field('db', T('מסדים שחייבים גיבוי', 'Databases that must have a backup'), s.databases, v => updRow('Servers', i, 'databases', v), { field: `Servers[${i}].SqlDatabases` })}
            {field('ig', T('מסדים להתעלם מהם', 'Databases to ignore'), s.ignore, v => updRow('Servers', i, 'ignore', v), { field: `Servers[${i}].SqlIgnoreDatabases` })}
          </div>
          <button type="button" className="btn sm ghost" onClick={() => upd('Servers', f.Servers.filter((_, j) => j !== i))}>{T('הסר שרת', 'Remove server')}</button>
        </fieldset>
      ))}
      <div><button type="button" className="btn" onClick={() => upd('Servers', [...f.Servers, { ...EMPTY_SERVER }])}>{T('הוסף שרת', 'Add a server')}</button></div>
      {field('Targets', T('יעדים נוספים לבחירה מהירה', 'More targets for quick selection'), f.Targets, v => upd('Targets', v), { hint: T('שמות מחשבים, מופרדים בפסיק', 'Computer names, separated by commas') })}
    </section>,
    <section className="panel form" key="more" aria-labelledby="s3">
      <h2 id="s3">{T('גיבויים, ספים ותוכנות', 'Backups, limits and software')}</h2>
      {f.BackupFolders.map((b, i) => (
        <fieldset className="rowbox" key={i}>
          <legend>{T(`תיקיית גיבוי ${i + 1}`, `Backup folder ${i + 1}`)}</legend>
          <div className="params">
            {field('p', T('נתיב', 'Path'), b.Path, v => updRow('BackupFolders', i, 'Path', v), { field: `BackupFolders[${i}].Path`, ph: '\\\\SERVER\\Backup' })}
            {field('h', T('להתריע אם הקובץ האחרון ישן מ (שעות)', 'Alert when the newest file is older than (hours)'), b.MaxAgeHours, v => updRow('BackupFolders', i, 'MaxAgeHours', v), { field: `BackupFolders[${i}].MaxAgeHours`, num: true })}
          </div>
          <button type="button" className="btn sm ghost" onClick={() => upd('BackupFolders', f.BackupFolders.filter((_, j) => j !== i))}>{T('הסר תיקייה', 'Remove folder')}</button>
        </fieldset>
      ))}
      <div><button type="button" className="btn" onClick={() => upd('BackupFolders', [...f.BackupFolders, { Path: '', MaxAgeHours: '26' }])}>{T('הוסף תיקיית גיבוי', 'Add a backup folder')}</button></div>
      <div className="params">
        {field('DiskWarnPercent', T('אזהרת דיסק: פחות מ (אחוז פנוי)', 'Disk warning: below (percent free)'), f.DiskWarnPercent, v => upd('DiskWarnPercent', v), { num: true })}
        {field('DiskCriticalPercent', T('דיסק קריטי: פחות מ (אחוז פנוי)', 'Disk critical: below (percent free)'), f.DiskCriticalPercent, v => upd('DiskCriticalPercent', v), { num: true })}
        {field('SqlFullBackupMaxHours', T('גיבוי SQL מלא: לכל היותר לפני (שעות)', 'Full SQL backup: no older than (hours)'), f.SqlFullBackupMaxHours, v => upd('SqlFullBackupMaxHours', v), { num: true })}
        {field('StandardApps', T('תוכנות תקניות (מזהי winget)', 'Standard software (winget IDs)'), f.StandardApps, v => upd('StandardApps', v), { ph: '7zip.7zip, Google.Chrome' })}
        {field('DefenderIgnoreThreats', T('איומי Defender להתעלם מהם', 'Defender threats to ignore'), f.DefenderIgnoreThreats, v => upd('DefenderIgnoreThreats', v))}
        {field('VirusTotalApiKey', T('מפתח VirusTotal', 'VirusTotal key'), f.VirusTotalApiKey, v => upd('VirusTotalApiKey', v), { type: 'password', hint: view.hasVtKey ? T('כבר שמור מפתח. ריק = בלי שינוי.', 'A key is already saved. Empty = no change.') : T('לא חובה. נשמר בקובץ ההגדרות במחשב הזה.', 'Optional. Kept in the settings file on this computer.') })}
      </div>
      {view.hasVtKey && <label className="chk"><input type="checkbox" checked={f.clearVtKey} onChange={e => upd('clearVtKey', e.target.checked)} />{T('למחוק את המפתח השמור', 'Delete the saved key')}</label>}
    </section>
  ];

  const last = step === sections.length - 1;
  const test = saved || !wizard ? (
    <section className="panel form" aria-labelledby="s4">
      <h2 id="s4">{T('בדיקת חיבור', 'Connection test')}</h2>
      <p className="soft">{names.length ? T('בדיקת קריאה בלבד: האם אפשר להריץ פקודות מרחוק על כל שרת.', 'A read-only test: can commands run remotely on each server.') : T('אין שרתים בהגדרות, ולכן אין מה לבדוק. הכלים למחשב הזה עובדים גם בלי.', 'There are no servers in the settings, so there is nothing to test. Tools for this computer work without them.')}</p>
      {names.length > 0 && <div><button type="button" className="btn" onClick={testAll} disabled={testing || !saved && problems.length > 0}>{testing ? T('בודק…', 'Testing…') : T(`בדוק ${count(names.length, 'שרת אחד', 'שרתים')}`, `Test ${count(names.length, '1 server', 'servers')}`)}</button></div>}
      <ul className="tests" aria-live="polite">
        {names.filter(x => tests[x]).map(x => (
          <li key={x}><bdi className="mono">{x}</bdi><span className="st" data-c={tests[x].s === 'run' ? '' : tests[x].s}>{tests[x].s === 'run' ? T('בודק…', 'Testing…') : tests[x].s === 'ok' ? T('מחובר', 'Connected') : T('אין חיבור', 'No connection')}</span>{tests[x].why && <span className="soft" dir="auto">{tests[x].why}</span>}</li>
        ))}
      </ul>
    </section>
  ) : null;

  return (
    <div className="settings" ref={box}>
      <div className="tool-head">
        <h1 className="tool-title">{wizard ? T('הגדרה ראשונה', 'First setup') : T('הגדרות', 'Settings')}</h1>
        <p className="tool-desc">{wizard ? T('שלושה שלבים קצרים. אפשר לדלג על כל שדה ולהשלים אחר כך.', 'Three short steps. You can skip any field and fill it in later.') : T('השינויים נכנסים לתוקף מיד אחרי השמירה.', 'Changes take effect as soon as you save.')}</p>
        <bdi className="mono soft-3">{view.path}</bdi>
        {view.state === 'broken' && <div className="errors" role="alert">{T('הקובץ הקיים הוא לא JSON תקין ולכן הטופס ריק. שמירה תחליף אותו, והקובץ הישן יישמר בשם config.previous.json.', 'The existing file is not valid JSON, so this form is empty. Saving replaces it, and the old file is kept as config.previous.json.')}</div>}
        {wizard && !saved && (
          <ol className="steps">
            {[T('הארגון', 'Organisation'), T('שרתים', 'Servers'), T('גיבויים וספים', 'Backups and limits')].map((s, i) => <li key={s} aria-current={i === step ? 'step' : undefined} data-done={i < step || undefined}>{s}</li>)}
          </ol>
        )}
      </div>
      <form onSubmit={e => { e.preventDefault(); if (wizard && !last) setStep(step + 1); else save(); }}>
        {wizard ? (!saved && sections[step]) : sections}
        {!(wizard && saved) && (
          <div className="run-row sticky">
            <button type="submit" className="btn primary lg" disabled={saving}>{wizard && !last ? T('הבא', 'Next') : saving ? T('שומר…', 'Saving…') : T('שמור', 'Save')}</button>
            {wizard && step > 0 && <button type="button" className="btn lg" onClick={() => setStep(step - 1)}>{T('חזרה', 'Back')}</button>}
            {wizard && <button type="button" className="btn ghost lg" onClick={onHome}>{T('לדלג בינתיים', 'Skip for now')}</button>}
            {problems.length > 0 && <span className="ferr" role="alert">{T(`לא נשמר: ${problems.length === 1 ? 'שדה אחד צריך' : `${problems.length} שדות צריכים`} תיקון`, `Not saved: ${problems.length === 1 ? '1 field needs' : `${problems.length} fields need`} a fix`)}</span>}
          </div>
        )}
      </form>
      {test}
      {wizard && saved && <div className="run-row"><button className="btn primary lg" onClick={onHome}>{T('סיום', 'Finish')}</button></div>}
    </div>
  );
}
