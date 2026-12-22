import { useLayoutEffect, useMemo, useRef, useState } from 'react';
import gsap from 'gsap';
import { statusClass, statusLabel, useLang, Value } from '../i18n.jsx';

const num = v => { const s = String(v).replace(/,/g, '').replace(/%$/, ''); return s !== '' && !isNaN(Number(s)) ? Number(s) : null; };
// תאריכים בפורמט dd/MM/yyyy HH:mm ממוינים לפי זמן ולא לפי אותיות
const date = v => { const m = /^(\d\d)\/(\d\d)\/(\d{4})(?: (\d\d):(\d\d))?/.exec(v); return m ? Number(`${m[3]}${m[2]}${m[1]}${m[4] || '00'}${m[5] || '00'}`) : null; };
const RANK = { crit: 0, warn: 1, ok: 2, '': 3 };
// ערך טכני שלם (נתיב, כתובת, מזהה) נשאר משמאל לימין גם בעברית
const TECH = /^(?:[A-Za-z]:\\|\\\\|https?:\/\/|[\w.+-]+@[\w.-]+$|[0-9A-Fa-f:.-]{7,}$|\.?\\?[A-Z0-9_]+\\\S+$)/;
const PAGE = 300;
const reduce = typeof window !== 'undefined' && window.matchMedia('(prefers-reduced-motion: reduce)').matches;

function Secret({ value }) {
  const { T } = useLang();
  const [shown, setShown] = useState(false);
  const [copied, setCopied] = useState(false);
  if (!value) return null;
  return (
    <span className="secret-w">
      <button type="button" className="secret" aria-pressed={shown} aria-label={shown ? T(`להסתיר: ${value}`, `Hide: ${value}`) : T('להציג את הערך הסודי', 'Show the secret value')} onClick={() => setShown(s => !s)}>
        {shown ? value : '••••••••••'}
      </button>
      <button type="button" className="linkb" onClick={() => navigator.clipboard.writeText(value).then(() => { setCopied(true); setTimeout(() => setCopied(false), 1500); }, () => {})}>
        {copied ? T('הועתק', 'Copied') : T('העתק', 'Copy')}
      </button>
    </span>
  );
}

export default function ResultsTable({ result, runKey }) {
  const { T, lang } = useLang();
  const { columns, data, codes, statusCol: si, secretCols } = result;
  const [sort, setSort] = useState({ i: -1, dir: 1 });
  const [q, setQ] = useState('');
  const [sf, setSf] = useState('');
  const [limit, setLimit] = useState(PAGE);
  const bodyRef = useRef(null);

  const counts = useMemo(() => {
    const c = { crit: 0, warn: 0, ok: 0 };
    if (si >= 0) codes.forEach(x => { const k = statusClass(x); if (k) c[k]++; });
    return c;
  }, [codes, si]);

  const rows = useMemo(() => {
    let r = data.map((x, i) => ({ x, c: statusClass(codes[i]), k: i }));
    if (sf) r = r.filter(o => o.c === sf);
    const s = q.trim().toLowerCase();
    // עמודות סודיות לא נכנסות לחיפוש, כדי שלא יחשפו ערך דרך הסינון
    if (s) r = r.filter(o => o.x.some((v, i) => !secretCols.includes(i) && String(i === si ? statusLabel(v, lang) : v).toLowerCase().includes(s)));
    if (sort.i >= 0) {
      const i = sort.i;
      r = [...r].sort((a, b) => {
        if (i === si) return (RANK[a.c] - RANK[b.c]) * sort.dir;
        const va = a.x[i], vb = b.x[i];
        if (va === '' || vb === '') return (va === '') - (vb === '');   // ריקים תמיד בסוף
        for (const f of [date, num]) { const na = f(va), nb = f(vb); if (na !== null && nb !== null) return (na - nb) * sort.dir; }
        return String(va).localeCompare(String(vb), lang, { numeric: true }) * sort.dir;
      });
    }
    return r;
  }, [data, codes, q, sf, sort, si, lang, secretCols]);

  // הופעה מדורגת של השורות, רק כשמגיעה תוצאה חדשה (לא בכל מיון או סינון)
  useLayoutEffect(() => {
    if (reduce || !bodyRef.current) return;
    const tr = Array.from(bodyRef.current.children).slice(0, 18);
    if (!tr.length) return;
    const t = gsap.fromTo(tr, { opacity: 0, y: 6 }, { opacity: 1, y: 0, duration: 0.28, ease: 'power3.out', stagger: 0.025, clearProps: 'transform,opacity' });
    return () => { t.progress(1).kill(); };
  }, [runKey]);

  const toggle = i => setSort(s => (s.i === i ? (s.dir === 1 ? { i, dir: -1 } : { i: -1, dir: 1 }) : { i, dir: 1 }));
  const shown = rows.slice(0, limit);

  return (
    <>
      <div className="res-bar">
        {si >= 0 && (
          <div className="sfilter" role="group" aria-label={T('סינון לפי מצב', 'Filter by status')}>
            {[['crit', T('בעיה', 'Problem')], ['warn', T('לבדוק', 'Review')], ['ok', T('תקין', 'OK')]].map(([k, l]) => (
              <button key={k} className="sf" data-c={k} aria-pressed={sf === k} disabled={!counts[k]} onClick={() => setSf(v => (v === k ? '' : k))}>
                {l}<b>{counts[k]}</b>
              </button>
            ))}
          </div>
        )}
        <span className="grow" />
        <span className="res-sub" role="status">{rows.length !== data.length ? T(`${rows.length} מתוך ${data.length}`, `${rows.length} of ${data.length}`) : ''}</span>
        <input className="filter" value={q} onChange={e => setQ(e.target.value)} placeholder={T('סינון בתוצאות', 'Filter the results')} aria-label={T('סינון בתוצאות', 'Filter the results')} />
      </div>
      <div className="table-wrap" tabIndex={0} role="region" aria-label={T('טבלת תוצאות', 'Results table')}>
        <table className="grid">
          <thead>
            <tr>{columns.map((c, i) => (
              <th key={i} scope="col" aria-sort={sort.i === i ? (sort.dir === 1 ? 'ascending' : 'descending') : undefined}>
                <button type="button" className="th" onClick={() => toggle(i)}>{c}<span className="arr" aria-hidden="true">{sort.i === i ? (sort.dir === 1 ? '↑' : '↓') : ''}</span></button>
              </th>
            ))}</tr>
          </thead>
          <tbody ref={bodyRef}>
            {shown.map(({ x, c, k }) => (
              <tr key={k} data-c={c}>
                {x.map((v, i) => {
                  if (i === si) return <td key={i}>{v ? <span className="st" data-c={statusClass(v)}>{statusLabel(v, lang)}</span> : null}</td>;
                  if (secretCols.includes(i)) return <td key={i}><Secret value={v} /></td>;
                  if (TECH.test(v)) return <td key={i}><span className="cellmono">{v}</span></td>;
                  return <td key={i}><Value>{v}</Value></td>;
                })}
              </tr>
            ))}
          </tbody>
        </table>
        {rows.length > limit && <div className="more"><button className="btn" onClick={() => setLimit(l => l + PAGE)}>{T(`עוד ${Math.min(PAGE, rows.length - limit)} שורות`, `${Math.min(PAGE, rows.length - limit)} more rows`)}</button></div>}
        {rows.length === 0 && (
          <div className="empty">{T('אין שורות שמתאימות לסינון', 'No rows match the filter')}<div><button className="btn sm" onClick={() => { setQ(''); setSf(''); }}>{T('ניקוי הסינון', 'Clear the filter')}</button></div></div>
        )}
      </div>
    </>
  );
}
