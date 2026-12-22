import { Fragment, useEffect, useRef, useState } from 'react';
import { useLang } from '../i18n.jsx';

// חלון אחד לכל הדיאלוגים: פוקוס נשאר בפנים, Escape סוגר, והפוקוס חוזר למקום שממנו נפתח
function Modal({ onClose, className = 'dialog', top = false, children, as: Tag = 'div', ...rest }) {
  const box = useRef(null);
  const close = useRef(onClose);
  close.current = onClose;
  useEffect(() => {
    const back = document.activeElement;
    const items = () => [...box.current.querySelectorAll('button, input, select, textarea, a[href]')].filter(x => !x.disabled && x.tabIndex >= 0);
    (box.current.querySelector('[data-first]') || items()[0])?.focus();
    const key = e => {
      if (e.key === 'Escape') { e.preventDefault(); close.current(); return; }
      if (e.key !== 'Tab') return;
      const l = items();
      if (!l.length) return;
      const i = l.indexOf(document.activeElement);
      if (e.shiftKey && i <= 0) { e.preventDefault(); l[l.length - 1].focus(); }
      else if (!e.shiftKey && (i === l.length - 1 || i < 0)) { e.preventDefault(); l[0].focus(); }
    };
    window.addEventListener('keydown', key);
    return () => { window.removeEventListener('keydown', key); setTimeout(() => back?.isConnected && back.focus?.({ preventScroll: true })); };
  }, []);
  return (
    <div className={`overlay ${top ? 'top' : ''}`} onMouseDown={e => e.target === e.currentTarget && onClose()}>
      <Tag ref={box} className={className} aria-modal="true" {...rest}>{children}</Tag>
    </div>
  );
}

export function ConfirmDialog({ tool, target, params, onYes, onNo }) {
  const { T, lang } = useLang();
  const sens = tool.risk === 'sensitive';
  const shown = (tool.params || []).filter(p => p.type !== 'credential' && params[p.name]);
  const val = p => (p.type === 'yesno' ? (params[p.name] === 'yes' ? T('כן', 'Yes') : T('לא', 'No')) : params[p.name]);
  return (
    <Modal onClose={onNo} data-r={tool.risk} role="alertdialog" aria-labelledby="cf-t" aria-describedby="cf-d">
      <h2 id="cf-t">{sens ? T('להציג מידע רגיש?', 'Show sensitive data?') : T('להריץ את הפעולה?', 'Run this action?')}</h2>
      <p id="cf-d">{sens ? T('התוצאה תופיע על המסך. כדאי לוודא שאף אחד לא רואה אותו.', 'The result will appear on the screen. Make sure nobody else can see it.') : T('זו פעולה שמשנה משהו ביעד. כדאי לעבור על מה שיקרה לפני שממשיכים.', 'This action changes something on the target. Read what will happen before you continue.')}</p>
      <dl className="kv">
        <dt>{T('כלי', 'Tool')}</dt><dd>{tool.title[lang]}</dd>
        <dt>{T('יעד', 'Target')}</dt><dd><bdi className="mono">{target}</bdi></dd>
        {shown.map(p => (<Fragment key={p.name}><dt>{p.label[lang]}</dt><dd><bdi>{val(p)}</bdi></dd></Fragment>))}
      </dl>
      <pre className="actions-list">{(tool.actions || tool.desc)[lang]}</pre>
      <div className="row">
        <button className="btn ghost" onClick={onNo}>{T('ביטול', 'Cancel')}</button>
        <button data-first className={`btn ${sens ? 'sensb' : 'warnb'}`} onClick={onYes}>{sens ? T('הצג', 'Show') : T('הרץ', 'Run')}</button>
      </div>
    </Modal>
  );
}

export function CredDialog({ current, onSave, onClear, onClose }) {
  const { T } = useLang();
  const [u, setU] = useState('');
  const [p, setP] = useState('');
  return (
    <Modal as="form" onClose={onClose} role="dialog" aria-labelledby="cr-t" onSubmit={e => { e.preventDefault(); if (u) onSave(u, p); }}>
      <h2 id="cr-t">{T('הרצה מרחוק עם משתמש אחר', 'Run remotely as another user')}</h2>
      <p>{current ? T(`כרגע מריץ כ-${current}.`, `Now running as ${current}.`) : T('כרגע מריץ כמשתמש שפתח את הכלי.', 'Now running as the user who opened the toolkit.')} {T('הסיסמה נשמרת רק בזיכרון של הכלי עד שהוא נסגר.', 'The password is kept only in memory until the toolkit closes.')}</p>
      <div className="field"><label htmlFor="cu">{T('משתמש', 'User')}</label><input id="cu" className="input ltr" value={u} onChange={e => setU(e.target.value)} placeholder="DOMAIN\user" autoComplete="off" /></div>
      <div className="field"><label htmlFor="cp">{T('סיסמה', 'Password')}</label><input id="cp" className="input ltr" type="password" value={p} onChange={e => setP(e.target.value)} autoComplete="off" /></div>
      <div className="row">
        {current && <button type="button" className="btn ghost" onClick={onClear}>{T('חזרה למשתמש הנוכחי', 'Back to the current user')}</button>}
        <button type="button" className="btn" onClick={onClose}>{T('ביטול', 'Cancel')}</button>
        <button type="submit" className="btn primary" disabled={!u}>{T('שמור', 'Save')}</button>
      </div>
    </Modal>
  );
}

export function SimpleConfirm({ title, text, yes, onYes, onNo }) {
  const { T } = useLang();
  return (
    <Modal onClose={onNo} data-r="sensitive" role="alertdialog" aria-labelledby="sc-t" aria-describedby="sc-d">
      <h2 id="sc-t">{title}</h2>
      <p id="sc-d">{text}</p>
      <div className="row">
        <button className="btn ghost" data-first onClick={onNo}>{T('ביטול', 'Cancel')}</button>
        <button className="btn sensb" onClick={onYes}>{yes}</button>
      </div>
    </Modal>
  );
}

// חיפוש בשתי השפות, כל מילה בנפרד: "printer fix" ו"מדפסת תיקון" מוצאים את אותו כלי
export function matchTool(t, q, cats) {
  const c = cats.find(x => x.id === t.category);
  const hay = `${t.title.he} ${t.title.en} ${t.desc.he} ${t.desc.en} ${c.he} ${c.en} ${t.id}`;
  const flat = x => x.toLowerCase().replace(/[-\u05BE]/g, '');   // Wi-Fi = WiFi
  return flat(q).trim().split(/\s+/).every(w => flat(hay).includes(w));
}

export function Palette({ boot, onPick, onClose }) {
  const { T, lang } = useLang();
  const [q, setQ] = useState('');
  const [i, setI] = useState(0);
  const listRef = useRef(null);
  const list = boot.tools.filter(t => matchTool(t, q, boot.categories)).slice(0, 40);
  useEffect(() => { listRef.current?.querySelector('[aria-selected="true"]')?.scrollIntoView({ block: 'nearest' }); }, [i]);
  const key = e => {
    if (e.key === 'ArrowDown') { e.preventDefault(); setI(x => Math.min(list.length - 1, x + 1)); }
    if (e.key === 'ArrowUp') { e.preventDefault(); setI(x => Math.max(0, x - 1)); }
    if (e.key === 'Enter' && list[i]) onPick(list[i].id);
  };
  const title = T('חיפוש כלי', 'Find a tool');
  return (
    <Modal onClose={onClose} top className="palette" role="dialog" aria-label={title}>
      <input value={q} onChange={e => { setQ(e.target.value); setI(0); }} onKeyDown={key} placeholder={T('מה צריך לעשות? למשל: נעול, גיבוי, מדפסת', 'What do you need? For example: locked, backup, printer')}
             role="combobox" aria-expanded="true" aria-controls="pal-list" aria-autocomplete="list" aria-label={title} aria-activedescendant={list[i] ? `pal-${list[i].id}` : undefined} />
      <ul className="pal-list" id="pal-list" role="listbox" aria-label={title} ref={listRef}>
        {list.map((t, n) => (
          <li key={t.id} id={`pal-${t.id}`} className="pal-item" role="option" aria-selected={n === i} onMouseMove={() => setI(n)} onClick={() => onPick(t.id)}>
            <span className="risk-dot" data-r={t.risk} />
            <span>{t.title[lang]}<span className="d">{t.desc[lang]}</span></span>
            <span className="c">{boot.categories.find(c => c.id === t.category)[lang]}</span>
          </li>
        ))}
      </ul>
      {list.length === 0 && <div className="empty" role="status">{T('אין כלי שמתאים', 'No tool matches')}</div>}
    </Modal>
  );
}
