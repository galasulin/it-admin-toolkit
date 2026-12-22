import { useMemo, useState } from 'react';
import { useLang } from '../i18n.jsx';
import { matchTool } from './Dialogs.jsx';

const Chevron = () => (
  <svg width="10" height="10" viewBox="0 0 10 10" aria-hidden="true"><path d="M2 3.5 5 6.5 8 3.5" stroke="currentColor" strokeWidth="1.5" fill="none" strokeLinecap="round" /></svg>
);
const ICONS = {
  home: 'M2 7.5 8 2.5l6 5V14H10v-4H6v4H2z',
  health: 'M1.5 8.5h3l2-5 3 9 2-4h3',
  settings: 'M2 4.5h7M12 4.5h2M2 11.5h2M7 11.5h7M10.5 3v3M5.5 10v3'
};

export default function Sidebar({ boot, favs, selected, onSelect, runningIds, onPalette }) {
  const { T, lang } = useLang();
  const [q, setQ] = useState('');
  const [closed, setClosed] = useState({});
  const groups = useMemo(() => {
    const g = boot.categories.map(c => ({ id: c.id, name: c[lang], tools: boot.tools.filter(t => t.category === c.id && (!q.trim() || matchTool(t, q, boot.categories))) })).filter(x => x.tools.length);
    const f = favs.map(id => boot.tools.find(t => t.id === id)).filter(Boolean);
    return f.length && !q.trim() ? [{ id: 'fav', name: T('מועדפים', 'Favourites'), tools: f }, ...g] : g;
  }, [boot, q, lang, favs]);

  const nav = [['home', null, T('סקירה', 'Overview')], ['health', '#health', T('בדיקת מערכת', 'System check')], ['settings', '#settings', T('הגדרות', 'Settings')]];
  return (
    <aside className="side" aria-label={T('כלים', 'Tools')}>
      <div className="side-search">
        <div className="search">
          <input type="text" value={q} onChange={e => setQ(e.target.value)} placeholder={T('חיפוש כלי', 'Find a tool')} aria-label={T('חיפוש כלי', 'Find a tool')}
                 onKeyDown={e => { if (e.key === 'Escape') setQ(''); }} />
          <button className="kbd" onClick={onPalette} aria-label={T('חיפוש מהיר, Ctrl K', 'Quick search, Ctrl K')}>Ctrl K</button>
        </div>
      </div>
      <nav className="side-scroll" aria-label={T('ניווט', 'Navigation')}>
        {nav.map(([k, id, label]) => (
          <button key={k} className="home-link" data-intro-item aria-current={selected === id ? 'page' : undefined} onClick={() => onSelect(id)}>
            <svg width="15" height="15" viewBox="0 0 16 16" aria-hidden="true"><path d={ICONS[k]} fill="none" stroke="currentColor" strokeWidth="1.4" strokeLinejoin="round" strokeLinecap="round" /></svg>
            {label}
          </button>
        ))}
        {groups.map(g => {
          const open = q ? true : !closed[g.id];
          return (
            <div className="cat" key={g.id} data-intro-item>
              <button className="cat-h" aria-expanded={open} onClick={() => setClosed(c => ({ ...c, [g.id]: open }))}>
                <span>{g.name}</span>
                <span className="cat-n"><span className="n">{g.tools.length}</span><Chevron /></span>
              </button>
              {open && g.tools.map(t => (
                <button key={t.id} className="tool-btn" aria-current={selected === t.id ? 'page' : undefined} onClick={() => onSelect(t.id)}>
                  <span className="risk-dot" data-r={t.risk} aria-hidden="true" />
                  <span>{t.title[lang]}</span>
                  {runningIds.includes(t.id) && <span className="run-ind" role="img" aria-label={T('רץ עכשיו', 'Running')} />}
                </button>
              ))}
            </div>
          );
        })}
        {groups.length === 0 && <div className="empty">{T('לא נמצא כלי בשם הזה', 'No tool with that name')}</div>}
      </nav>
      <div className="side-foot">
        <span><i className="risk-dot" data-r="read" />{T('קריאה', 'Read')}</span>
        <span><i className="risk-dot" data-r="change" />{T('שינוי', 'Change')}</span>
        <span><i className="risk-dot" data-r="sensitive" />{T('רגיש', 'Sensitive')}</span>
        <span className="ver mono">v{boot.version}</span>
      </div>
    </aside>
  );
}
