import SpotlightCard from '../bits/SpotlightCard.jsx';
import CountUp from '../bits/CountUp.jsx';
import { count, runClass, runLabel, statusClass, statusLabel, useLang, Value } from '../i18n.jsx';

const QUICK = ['srv-health', 'srv-sql-backups', 'ad-locked', 'ad-find', 'ws-sysinfo', 'ws-disk', 'net-test', 'm365-fwd'];
const dark = typeof window !== 'undefined' && window.matchMedia('(prefers-color-scheme: dark)').matches;
const spot = { theme: dark ? 'dark' : 'light', spotlightColor: dark ? '#5b8cff' : '#2457d6', intensity: dark ? 0.12 : 0.06, borderGlow: 0.45, style: { '--spotlight-card-surface': 'var(--surface)', padding: 0, borderRadius: 16 } };

function greeting(T) {
  const h = new Date().getHours();
  if (h < 5) return T('לילה טוב', 'Good evening');
  if (h < 12) return T('בוקר טוב', 'Good morning');
  if (h < 17) return T('צהריים טובים', 'Good afternoon');
  if (h < 21) return T('ערב טוב', 'Good evening');
  return T('לילה טוב', 'Good evening');
}

function Banners({ boot, onSelect }) {
  const { T } = useLang();
  const s = boot.configState;
  const p = boot.configProblems[0];
  return (
    <>
      {s !== 'ok' && (
        <div className="banner" role="status">
          <span>
            {s === 'missing' && <><b>{T('עוד אין הגדרות.', 'There are no settings yet.')}</b> {T('הכלים למחשב הזה כבר עובדים. לשרתים ול-AD צריך להוסיף כמה פרטים.', 'Tools for this computer already work. Servers and AD need a few details.')}</>}
            {s === 'example' && <><b>{T('ההגדרות עדיין לדוגמה.', 'The settings are still the example.')}</b> {T('צריך למלא את בקר הדומיין והשרתים שלך.', 'Fill in your domain controller and servers.')}</>}
            {s === 'broken' && <><b>{T('קובץ ההגדרות לא נקרא.', 'The settings file could not be read.')}</b> {p?.line ? T(`יש שגיאת כתיב ליד שורה ${p.line} ב-config.json.`, `There is a syntax error near line ${p.line} of config.json.`) : T('config.json הוא לא JSON תקין.', 'config.json is not valid JSON.')}</>}
            {s === 'invalid' && <><b>{T('יש שגיאה בהגדרות.', 'There is a mistake in the settings.')}</b> {T('השדה: ', 'Field: ')}<bdi className="mono">{p?.field}</bdi></>}
          </span>
          <button className="btn" onClick={() => onSelect('#settings')}>{s === 'missing' || s === 'example' ? T('להגדרה', 'Set up') : T('לתיקון', 'Fix it')}</button>
        </div>
      )}
      {!boot.installed && boot.admin && (
        <div className="banner" role="status">
          <span><b>{T('הרצה ניידת.', 'Portable run.')}</b> {T('הכלי רץ כמנהל מתיקייה שגם תוכנות אחרות של המשתמש יכולות לשנות. לשימוש קבוע מריצים את Install.cmd.', 'The toolkit runs as administrator from a folder that other programs of this user can change. For regular use, run Install.cmd.')}</span>
        </div>
      )}
    </>
  );
}

export default function Home({ boot, favs, onSelect, onRunDaily, onRerun, onOpen, dailyRunning }) {
  const { T, lang } = useLang();
  const d = boot.daily;
  const name = (boot.user.split('\\')[1] || '').trim();
  const find = id => boot.tools.find(t => t.id === id);
  const quick = (favs.length ? favs : QUICK).map(find).filter(Boolean).slice(0, 8);
  const cat = t => boot.categories.find(c => c.id === t.category)[lang];
  const hist = boot.history.filter(h => find(h.id)).slice(0, 12);
  return (
    <div>
      <Banners boot={boot} onSelect={onSelect} />
      <div className="home-h" data-intro>
        <div>
          <h1>{name ? <>{greeting(T)}, <bdi>{name}</bdi></> : greeting(T)}</h1>
          <p>{T(`${boot.tools.length} כלים, ${count(boot.serverCount, 'שרת אחד', 'שרתים')} בהגדרות.`, `${boot.tools.length} tools, ${count(boot.serverCount, '1 server', 'servers')} in the settings.`)} {T('מחובר כ-', 'Signed in as ')}<bdi className="mono">{boot.user}</bdi></p>
        </div>
        <button className="btn primary lg" onClick={onRunDaily} disabled={dailyRunning || !boot.serverCount && !boot.dc}
                title={!boot.serverCount && !boot.dc ? T('צריך להוסיף שרתים בהגדרות', 'Add servers in the settings first') : undefined}>
          {dailyRunning ? T('הצ\'קליסט רץ…', 'The checklist is running…') : T('הרץ צ\'קליסט בוקר', 'Run the morning checklist')}
        </button>
      </div>

      <div className="home-grid">
        <SpotlightCard {...spot} data-intro>
          <div className="daily">
            <div className="daily-top">
              <h2>{T('צ\'קליסט אחרון', 'Last checklist')}</h2>
              <span className="when">{d ? <bdi>{d.when}</bdi> : T('עוד לא רץ', 'Not run yet')}</span>
            </div>
            <div className="nums">
              {[['crit', T('קריטי', 'Critical'), d?.crit], ['warn', T('לבדוק', 'To review'), d?.warn], ['ok', T('תקין', 'OK'), d?.ok]].map(([c, l, v]) => (
                <div className="num" data-c={c} key={c}>
                  <span className="v">{d ? <CountUp to={v || 0} duration={0.9} /> : '–'}</span>
                  <span className="l">{l}</span>
                </div>
              ))}
            </div>
            {d && d.top && d.top.length > 0 ? (
              <ul className="issues">
                {d.top.map((x, i) => (
                  <li key={i}>
                    <span className="st" data-c={statusClass(x.status)}>{statusLabel(x.status, lang)}</span>
                    <span className="srv">{x.server}</span>
                    <span className="det" title={x.details}><Value>{x.item}</Value> · <Value>{x.details}</Value></span>
                  </li>
                ))}
              </ul>
            ) : (
              <p className="soft">
                {d ? T('הכול תקין בבדיקה האחרונה.', 'Everything was fine in the last check.') : T('הצ\'קליסט עובר על כל השרתים: דיסקים, שירותים, גיבויי SQL, Jobs, תעודות ומשתמשים נעולים.', 'The checklist goes over every server: disks, services, SQL backups, jobs, certificates and locked users.')}
              </p>
            )}
          </div>
        </SpotlightCard>

        <SpotlightCard {...spot} data-intro>
          <div className="quick">
            <h2 className="card-h">{favs.length ? T('המועדפים שלך', 'Your favourites') : T('כלים נפוצים', 'Common tools')}</h2>
            <div className="quick-grid">
              {quick.map(t => (
                <button key={t.id} className="qbtn" onClick={() => onSelect(t.id)}>
                  <b>{t.title[lang]}</b>
                  <span>{cat(t)}</span>
                </button>
              ))}
            </div>
            {!favs.length && <p className="soft">{T('כוכב ליד שם של כלי מוסיף אותו לכאן.', 'The star beside a tool name adds it here.')}</p>}
          </div>
        </SpotlightCard>
      </div>

      <section className="panel history" data-intro aria-labelledby="hist-t">
        <div className="hist-h">
          <h2 className="card-h" id="hist-t">{T('הרצות אחרונות', 'Recent runs')}</h2>
          <span className="grow" />
          <button className="btn ghost" onClick={() => onOpen('reports')}>{T('תיקיית הדוחות', 'Reports folder')}</button>
          <button className="btn ghost" onClick={() => onOpen('logs')}>{T('תיקיית הלוג', 'Log folder')}</button>
        </div>
        {hist.length ? (
          <div className="hist-wrap">
            <table className="hist">
              <thead className="sr"><tr><th>{T('מתי', 'When')}</th><th>{T('כלי', 'Tool')}</th><th>{T('יעד', 'Target')}</th><th>{T('תוצאה', 'Result')}</th><th>{T('שורות', 'Rows')}</th><th>{T('הרצה חוזרת', 'Run again')}</th></tr></thead>
              <tbody>
                {hist.map((h, i) => {
                  const t = find(h.id);
                  const ps = Object.entries(h.params || {}).map(([k, v]) => `${k}=${v}`).join(' · ');
                  return (
                    <tr key={i}>
                      <td className="t"><bdi>{h.when}</bdi></td>
                      <td><button className="linkb" onClick={() => onSelect(h.id)}>{t.title[lang]}</button>{ps && <span className="ps" title={ps}><bdi>{ps}</bdi></span>}</td>
                      <td><bdi className="mono soft-2">{h.target}</bdi></td>
                      <td><span className="st" data-c={runClass(h.status)}>{runLabel(h.status, lang)}</span></td>
                      <td className="soft-3">{T(count(h.rows, 'שורה אחת', 'שורות'), count(h.rows, '1 row', 'rows'))}</td>
                      <td className="end"><button className="btn sm" onClick={() => onRerun(h)} aria-label={T(`הרץ שוב: ${t.title.he}`, `Run again: ${t.title.en}`)}>{t.risk === 'read' ? T('הרץ שוב', 'Run again') : `${T('הרץ שוב', 'Run again')}…`}</button></td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        ) : <p className="soft">{T('עוד לא הורץ אף כלי. כל הרצה תופיע כאן, ואפשר יהיה להריץ אותה שוב.', 'No tool has run yet. Every run appears here, and you can run it again.')}</p>}
      </section>
    </div>
  );
}
