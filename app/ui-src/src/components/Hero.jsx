import DotGrid from '../bits/DotGrid.jsx';
import { useLang } from '../i18n.jsx';

const reduce = typeof window !== 'undefined' && window.matchMedia('(prefers-reduced-motion: reduce)').matches;

export default function Hero({ boot, target, setTarget, conn, onTest, onRdp, onMgmt, onCred, onLang, cred }) {
  const { T, lang } = useLang();
  const isLocal = !target || target.toLowerCase() === 'localhost' || target === '.' || target.toLowerCase() === boot.computer.toLowerCase();
  const state = isLocal ? 'local' : conn;
  const connText = {
    idle: T('לא נבדק', 'Not tested'), run: T('בודק…', 'Testing…'), ok: T('אפשר להריץ מרחוק', 'Ready to run remotely'),
    crit: T('אין גישה מרחוק', 'No remote access'), local: T('המחשב הזה', 'This computer')
  };
  return (
    <header className="hero">
      <div className="hero-bg" aria-hidden="true">
        <DotGrid dotSize={3} gap={17} baseColor="#24406b" activeColor="#8fb3ff" proximity={130} glow={0.35} swell={0.6}
                 shockRadius={220} shockStrength={3} intro={!reduce} mouseInteraction={!reduce} paused={reduce} />
      </div>
      <div className="hero-row">
        <div className="brand" data-intro>
          <div className="brand-mark" aria-hidden="true">
            <svg width="18" height="18" viewBox="0 0 18 18" fill="none"><path d="M3 5h12M3 9h7M3 13h10" stroke="#8fb3ff" strokeWidth="2" strokeLinecap="round" /></svg>
          </div>
          <div>
            <div className="brand-name">{T('ארגז כלים IT', 'IT Toolkit')}</div>
            <div className="brand-org">{boot.org}</div>
          </div>
        </div>

        <div className="target" data-intro>
          <label className="target-label" htmlFor="target">{T('עובדים על', 'Working on')}</label>
          <div className="target-field">
            <input id="target" className="target-input" value={target} spellCheck={false} autoComplete="off"
                   onChange={e => setTarget(e.target.value.trim())} placeholder="localhost" />
          </div>
          <span className="conn" data-s={state} role="status">
            <i aria-hidden="true" />{connText[state]}
          </span>
          <div className="target-chips hero-chips-wrap" role="group" aria-label={T('יעדים מההגדרות', 'Targets from the settings')}>
            {boot.targets.slice(0, 7).map(t => (
              <button key={t} className="chip-t" aria-pressed={t === target} onClick={() => setTarget(t)}>{t}</button>
            ))}
          </div>
        </div>

        <div className="hero-actions" data-intro>
          <button className="hbtn" onClick={onTest} disabled={isLocal}>{T('בדוק חיבור', 'Test connection')}</button>
          <button className="hbtn" onClick={onRdp} disabled={isLocal}>RDP</button>
          <button className="hbtn" onClick={onMgmt}>{T('ניהול מחשב', 'Manage')}</button>
          <button className={`hbtn ${cred ? 'on' : ''}`} onClick={onCred} title={cred ? T(`מריץ כ-${cred}`, `Running as ${cred}`) : T('מריץ כמשתמש הנוכחי', 'Running as the current user')}>
            {cred ? cred : T('הרשאות', 'Run as')}
          </button>
          <button className="hbtn" onClick={onLang} lang={lang === 'en' ? 'he' : 'en'}>{lang === 'en' ? 'עברית' : 'English'}</button>
        </div>
      </div>
    </header>
  );
}
