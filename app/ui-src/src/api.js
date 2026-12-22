// תקשורת עם השרת המקומי (PowerShell).
// הכתובת מכילה קוד חד-פעמי בלבד. הוא מוחלף מיד בטוקן ונמחק מהכתובת.
let token = '';

class ApiError extends Error {
  constructor(code, field = '', detail = '', data = null) { super(code); this.code = code; this.field = field; this.detail = detail; this.data = data; }
}

async function call(path, body) {
  let res;
  try {
    res = await fetch(path, {
      method: body ? 'POST' : 'GET',
      headers: { 'X-Tk-Token': token, 'Content-Type': 'application/json' },
      body: body ? JSON.stringify(body) : undefined
    });
  } catch { throw new ApiError('offline'); }
  let data = null;
  try { data = await res.json(); } catch { /* תשובה בלי גוף */ }
  if (!res.ok) throw new ApiError(data?.error || 'server', data?.field, data?.detail, data);
  return data;
}

async function connect() {
  const m = location.hash.match(/^#c=([0-9a-f]+)$/);
  if (m) {
    history.replaceState(null, '', location.pathname);
    token = (await call('/api/session', { code: m[1] })).token;
    try { sessionStorage.setItem('tk', token); } catch { /* חסום: רענון הדף ידרוש פתיחה מחדש */ }
    return;
  }
  try { token = sessionStorage.getItem('tk') || ''; } catch { /* חסום */ }
}

const ready = connect();
ready.catch(() => {});

export async function api(path, body) {
  await ready;
  return call(path, body);
}

export const sleep = ms => new Promise(r => setTimeout(r, ms));

// הרצה קצרה מחוץ למסך של כלי (בדיקת חיבור ממסך ההגדרות)
export async function runAndWait(toolId, target, lang) {
  const { id } = await api('/api/run', { toolId, target, params: {}, lang });
  for (;;) {
    await sleep(700);
    const j = await api(`/api/job?id=${id}`);
    if (j.state === 'done') { api('/api/forget', { id }).catch(() => {}); return j; }
  }
}
