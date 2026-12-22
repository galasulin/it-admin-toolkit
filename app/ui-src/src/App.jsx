import { useCallback, useEffect, useLayoutEffect, useRef, useState } from 'react';
import gsap from 'gsap';
import Lenis from 'lenis';
import { api } from './api.js';
import { LangContext, defaultLang, errorText, runClass, runLabel, statusClass, statusLabel, textFor } from './i18n.jsx';
import Hero from './components/Hero.jsx';
import Sidebar from './components/Sidebar.jsx';
import Home from './components/Home.jsx';
import ToolView from './components/ToolView.jsx';
import Settings from './components/Settings.jsx';
import Health from './components/Health.jsx';
import { ConfirmDialog, CredDialog, Palette, SimpleConfirm } from './components/Dialogs.jsx';

const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
const LONG_RUN = 10;   // שניות. מעל זה, אם החלון לא בחזית, מופיעה הודעת Windows בסיום

// אותו כלל כמו Protect-TkCsvValue בשרת: גם הדבקה באקסל לא תריץ נוסחה
const safeCell = v => {
  const s = String(v ?? '').replace(/[\t\r\n]+/g, ' ');
  return /^\s*[=+\-@\uFF1D\uFF0B\uFF0D\uFF20]/.test(s) && !/^[+-]?\d+([.,]\d+)*\s?%?$/.test(s) ? `'${s}` : s;
};

export default function App() {
  const [boot, setBoot] = useState(null);
  const [bootErr, setBootErr] = useState(null);
  const [lang, setLang] = useState(defaultLang);
  const [favs, setFavs] = useState([]);
  const [sel, setSel] = useState(null);            // null = סקירה, '#settings', '#health', או מזהה כלי
  const [prefill, setPrefill] = useState(null);    // { id, vals, n } מהרצה חוזרת
  const [target, setTarget] = useState('localhost');
  const [conn, setConn] = useState('idle');
  const [runs, setRuns] = useState({});            // toolId -> { id, state, seconds, target, result, ended }
  const [confirm, setConfirm] = useState(null);
  const [sensExport, setSensExport] = useState(null);
  const [palette, setPalette] = useState(false);
  const [credOpen, setCredOpen] = useState(false);
  const [toasts, setToasts] = useState([]);
  const mainRef = useRef(null);
  const innerRef = useRef(null);
  const appRef = useRef(null);
  const T = textFor(lang);

  const toast = useCallback((text, c = '') => {
    const id = Math.random();
    setToasts(t => [...t.slice(-3), { id, text, c }]);
    setTimeout(() => setToasts(t => t.filter(x => x.id !== id)), c === 'crit' ? 8000 : 4500);
  }, []);
  const fail = (e, tool) => toast(errorText(e, T, tool), 'crit');

  const loadBoot = useCallback(() => api('/api/bootstrap').then(b => { setBoot(b); return b; }), []);
  useEffect(() => {
    loadBoot().then(b => {
      if (b.lang) setLang(b.lang);
      setFavs(b.favorites || []);
      if (b.configState === 'missing') setSel('#settings');
    }).catch(setBootErr);
  }, [loadBoot]);

  useLayoutEffect(() => {
    document.documentElement.lang = lang;
    document.documentElement.dir = lang === 'en' ? 'ltr' : 'rtl';
    document.title = T('ארגז כלים IT', 'IT Toolkit');
  }, [lang]);

  const switchLang = () => {
    const l = lang === 'en' ? 'he' : 'en';
    setLang(l);
    api('/api/prefs', { lang: l }).catch(() => {});
  };
  const toggleFav = id => {
    const f = favs.includes(id) ? favs.filter(x => x !== id) : [...favs, id];
    setFavs(f);
    api('/api/prefs', { favorites: f }).catch(e => fail(e));
  };

  // דופק: כשהחלון נסגר, השרת נסגר לבד אחרי שלוש דקות
  useEffect(() => {
    const i = setInterval(() => api('/api/ping').catch(() => {}), 20000);
    api('/api/ping').catch(() => {});
    return () => clearInterval(i);
  }, []);

  // גלילה רכה באזור העבודה (Lenis), מסונכרנת לשעון של GSAP
  const ready = !!boot;
  useEffect(() => {
    if (!ready || reduce || !mainRef.current) return;
    const lenis = new Lenis({ wrapper: mainRef.current, content: innerRef.current, duration: 0.9, smoothWheel: true, prevent: n => n.classList?.contains('table-wrap') });
    const tick = t => lenis.raf(t * 1000);
    gsap.ticker.add(tick);
    gsap.ticker.lagSmoothing(0);
    return () => { gsap.ticker.remove(tick); lenis.destroy(); };
  }, [ready]);

  // רגע פתיחה אחד: היעד והכלים נכנסים בסדר אחד מתוזמר. אחר כך אין אנימציות כניסה.
  useLayoutEffect(() => {
    if (!ready || reduce || !appRef.current) return;
    const x = document.documentElement.dir === 'rtl' ? 12 : -12;
    const ctx = gsap.context(() => {
      const tl = gsap.timeline({ defaults: { ease: 'power3.out' } });
      tl.from('.hero [data-intro]', { opacity: 0, y: -10, duration: 0.5, stagger: 0.07 })
        .from('.side [data-intro-item]', { opacity: 0, x, duration: 0.35, stagger: 0.03 }, '-=0.3');
      if (document.querySelector('.main [data-intro]')) tl.from('.main [data-intro]', { opacity: 0, y: 14, duration: 0.45, stagger: 0.06, clearProps: 'transform' }, '-=0.35');
    }, appRef);
    return () => ctx.revert();
  }, [ready]);

  // Ctrl+K: פלטת פקודות, בלי אנימציה
  useEffect(() => {
    const h = e => {
      if ((e.ctrlKey || e.metaKey) && e.code === 'KeyK') { e.preventDefault(); setPalette(p => !p); }
    };
    window.addEventListener('keydown', h);
    return () => window.removeEventListener('keydown', h);
  }, []);

  useEffect(() => { setConn('idle'); }, [target]);

  const forget = useCallback(toolId => setRuns(x => {
    if (!x[toolId]) return x;
    api('/api/forget', { id: x[toolId].id }).catch(() => {});
    const { [toolId]: _, ...rest } = x;
    return rest;
  }), []);

  // מעבר מסך: גלילה למעלה, פוקוס לתחילת התוכן, ומחיקת תוצאה רגישה מהמסך שעזבנו
  const prev = useRef(null);
  const runsRef = useRef(runs);
  runsRef.current = runs;
  useEffect(() => {
    mainRef.current?.scrollTo({ top: 0 });
    if (prev.current !== sel) {
      if (runsRef.current[prev.current]?.result?.secret) forget(prev.current);
      if (prev.current !== null || sel !== null) mainRef.current?.focus({ preventScroll: true });
    }
    prev.current = sel;
  }, [sel, forget]);

  // מעקב אחרי כלים שרצים
  useEffect(() => {
    const live = Object.entries(runs).filter(([, r]) => r.state === 'running');
    if (!live.length) return;
    let off = false;
    const t = setTimeout(async () => {
      const next = {};
      for (const [toolId, r] of live) {
        const tool = boot.tools.find(tt => tt.id === toolId);
        try {
          const j = await api(`/api/job?id=${r.id}`);
          if (j.state === 'running') { next[toolId] = { ...r, seconds: j.seconds, miss: 0 }; continue; }
          next[toolId] = { ...r, state: 'done', result: j, ended: Date.now() };
          if (toolId === 'net-winrm') setConn(j.status !== 'OK' || j.codes.some(c => statusClass(c) === 'crit') ? 'crit' : 'ok');
          const away = document.hidden || !document.hasFocus();
          if (away && j.seconds >= LONG_RUN) api('/api/notify', { id: r.id }).catch(() => {});
          if (sel !== toolId || j.status !== 'OK') toast(`${tool.title[lang]}: ${runLabel(j.status, lang)}`, runClass(j.status) === 'crit' ? 'crit' : '');
          if (j.secret) setTimeout(() => setRuns(x => (x[toolId]?.id === r.id ? { ...x, [toolId]: { ...x[toolId], result: null, expired: true } } : x)), j.keepSeconds * 1000);
          loadBoot().catch(() => {});
        } catch (e) {
          // ניתוק רגעי לא מפיל הרצה. אחרי חמישה ניסיונות מציגים את השגיאה.
          if (e.code === 'offline' && (r.miss || 0) < 5) { next[toolId] = { ...r, miss: (r.miss || 0) + 1 }; continue; }
          next[toolId] = { ...r, state: 'done', ended: Date.now(), result: { status: 'FAILED', seconds: 0, columns: [], data: [], codes: [], secretCols: [], statusCol: -1, errors: [errorText(e, T)] } };
        }
      }
      if (!off) setRuns(x => { const y = { ...x }; for (const k of Object.keys(next)) if (y[k]?.id === next[k].id) y[k] = next[k]; return y; });
    }, 800);
    return () => { off = true; clearTimeout(t); };
  }, [runs, boot, sel, lang, toast, loadBoot]);

  const start = async (tool, vals, confirmed = false, tgt = target) => {
    if (!confirmed && tool.risk !== 'read') { setConfirm({ tool, vals, tgt }); return; }
    try {
      const r = await api('/api/run', { toolId: tool.id, target: tgt, params: vals, confirmed, lang });
      setRuns(x => ({ ...x, [tool.id]: { id: r.id, state: 'running', seconds: 0, target: r.target } }));
    } catch (e) { fail(e, tool); }
  };

  const stop = async tool => { const r = runs[tool.id]; if (r) await api('/api/stop', { id: r.id }).catch(e => fail(e)); };

  const byId = id => boot.tools.find(x => x.id === id);

  // הרצה חוזרת מההיסטוריה. כלי שמשנה משהו עובר שוב דרך חלון האישור.
  const rerun = h => {
    const tool = byId(h.id);
    if (!tool) return;
    const vals = {};
    (tool.params || []).forEach(p => { vals[p.name] = p.type === 'credential' ? { user: '', password: '' } : String(h.params?.[p.name] ?? ''); });
    const tgt = tool.runOn === 'target' && h.target ? h.target : target;
    if (tool.runOn === 'target') setTarget(tgt);
    setPrefill({ id: tool.id, vals, n: Date.now() });
    setSel(tool.id);
    if (!(tool.params || []).some(p => p.type === 'credential')) start(tool, vals, false, tgt);
  };

  const doExport = async (tool, run, kind, confirmSensitive = false) => {
    const res = run.result;
    if (kind === 'copy') {
      const cell = (v, i) => safeCell(i === res.statusCol ? statusLabel(v, res.lang) : v);
      const lines = [res.columns.map(safeCell).join('\t'), ...res.data.map(r => r.map(cell).join('\t'))].join('\n');
      await navigator.clipboard.writeText(lines).then(() => toast(T('הועתק. אפשר להדביק באקסל או במייל.', 'Copied. You can paste it into Excel or an email.'))).catch(() => toast(T('ההעתקה נחסמה', 'Copying was blocked'), 'crit'));
      return;
    }
    if (kind === 'open') { api('/api/open', { kind: 'file', path: res.saved }).catch(e => fail(e)); return; }
    if (res.secret && !confirmSensitive) { setSensExport({ tool, run, kind }); return; }
    try { const r = await api('/api/export', { id: run.id, format: kind, confirmSensitive }); toast(T(`נשמר ונפתח: ${r.path.split('\\').pop()}`, `Saved and opened: ${r.path.split('\\').pop()}`)); }
    catch (e) { fail(e); }
  };

  const open = (kind, extra = {}) => api('/api/open', { kind, ...extra }).catch(e => fail(e));

  if (bootErr) return (
    <LangContext.Provider value={lang}>
      <main className="empty screen-msg" role="alert"><h1>{T('אין חיבור לשרת המקומי', 'No connection to the local server')}</h1><p>{errorText(bootErr, T)}</p></main>
    </LangContext.Provider>
  );
  if (!boot) return <div className="empty screen-msg" role="status" aria-label={T('טוען', 'Loading')}><div className="spinner" /></div>;

  const tool = sel && sel[0] !== '#' ? byId(sel) : null;
  const runningIds = Object.entries(runs).filter(([, r]) => r.state === 'running').map(([k]) => k);
  const modal = !!(confirm || sensExport || credOpen || palette);
  const confirmTarget = c => (c.tool.runOn === 'dc' ? boot.dc : c.tool.runOn === 'target' ? (c.tgt || 'localhost') : T('המחשב שלך', 'Your computer'));

  return (
    <LangContext.Provider value={lang}>
      <div className="app" ref={appRef} inert={modal}>
        <a className="skip" href="#main" onClick={e => { e.preventDefault(); mainRef.current?.focus(); }}>{T('דילוג לתוכן', 'Skip to content')}</a>
        <Hero boot={boot} target={target} setTarget={setTarget} conn={runs['net-winrm']?.state === 'running' ? 'run' : conn} cred={boot.cred}
              onTest={() => { setSel('net-winrm'); start(byId('net-winrm'), {}); }}
              onRdp={() => open('rdp', { target })} onMgmt={() => open('mgmt', { target })}
              onCred={() => setCredOpen(true)} onLang={switchLang} />
        <Sidebar boot={boot} favs={favs} selected={sel} onSelect={setSel} runningIds={runningIds} onPalette={() => setPalette(true)} />
        <main className="main" id="main" ref={mainRef} tabIndex={-1}>
          <div className="main-inner" ref={innerRef}>
            {tool ? (
              <ToolView key={`${tool.id}-${prefill?.id === tool.id ? prefill.n : 0}`} tool={tool} boot={boot} target={target} run={runs[tool.id]}
                        initial={prefill?.id === tool.id ? prefill.vals : null} fav={favs.includes(tool.id)} onFav={() => toggleFav(tool.id)}
                        onRun={start} onStop={stop} onExport={doExport} onSettings={() => setSel('#settings')} />
            ) : sel === '#settings' ? (
              <Settings boot={boot} onSaved={() => loadBoot().catch(e => fail(e))} onHome={() => setSel(null)} toast={toast} />
            ) : sel === '#health' ? (
              <Health onSettings={() => setSel('#settings')} />
            ) : (
              <Home boot={boot} favs={favs} onSelect={setSel} onRerun={rerun} dailyRunning={runs['rep-daily']?.state === 'running'}
                    onRunDaily={() => { setSel('rep-daily'); start(byId('rep-daily'), {}); }} onOpen={open} />
            )}
          </div>
        </main>
      </div>

      {confirm && (
        <ConfirmDialog tool={confirm.tool} params={confirm.vals} target={confirmTarget(confirm)}
                       onNo={() => setConfirm(null)} onYes={() => { const c = confirm; setConfirm(null); start(c.tool, c.vals, true, c.tgt); }} />
      )}
      {sensExport && (
        <SimpleConfirm title={T('לשמור מידע רגיש בקובץ?', 'Save sensitive data to a file?')}
                       text={T('הקובץ יישמר בתיקיית הדוחות על הדיסק, עם הסיסמאות או המפתחות. מומלץ למחוק אותו אחרי השימוש.', 'The file is saved in the reports folder on the disk, with the passwords or keys in it. Delete it when you are done.')} yes={T('שמור', 'Save')}
                       onNo={() => setSensExport(null)} onYes={() => { const s = sensExport; setSensExport(null); doExport(s.tool, s.run, s.kind, true); }} />
      )}
      {credOpen && (
        <CredDialog current={boot.cred} onClose={() => setCredOpen(false)}
                    onSave={async (u, p) => { try { const r = await api('/api/cred', { user: u, password: p }); setBoot(b => ({ ...b, cred: r.cred })); setCredOpen(false); toast(T(`מריץ מעכשיו כ-${r.cred}`, `Running as ${r.cred} from now on`)); } catch (e) { fail(e); } }}
                    onClear={async () => { try { await api('/api/cred', { clear: true }); setBoot(b => ({ ...b, cred: null })); setCredOpen(false); toast(T('חזרה למשתמש הנוכחי', 'Back to the current user')); } catch (e) { fail(e); } }} />
      )}
      {palette && <Palette boot={boot} onClose={() => setPalette(false)} onPick={id => { setSel(id); setPalette(false); }} />}

      <div className="toasts" role="status" aria-live="polite">
        {toasts.map(t => <div key={t.id} className="toast" data-c={t.c}>{t.text}</div>)}
      </div>
    </LangContext.Provider>
  );
}
