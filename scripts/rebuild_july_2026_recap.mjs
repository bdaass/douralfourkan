#!/usr/bin/env node
/**
 * Rebuild July 2026 monthly recap for ALL branches/sections.
 *
 * - READ ONLY on parts/pages/attendance
 * - WRITE ONLY recap/{2026} field "07" (merge)
 * - N/R from pages studyHistory (same rules as app getGroupedCounts)
 * - P/A from teacher daily attendance/{2026} day keys (e.g. "4-7")
 * - Does not touch pages or attendance data
 *
 * Usage:
 *   node scripts/rebuild_july_2026_recap.mjs --dry-run
 *   node scripts/rebuild_july_2026_recap.mjs --apply
 *
 * Auth (staff write required):
 *   DIRECTOR_USER / DIRECTOR_PASS env, defaults to guest/guest
 */
import { setTimeout as sleep } from 'node:timers/promises';

const PROJECT = 'flutterdour';
const API_KEY = 'AIzaSyBwa7qAKBHshJzAyBPjNxZdObZMmBbmDPA';
const BASE = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents`;
const YEAR = '2026';
const MONTH = '07';
const HISTORY_RE = /^(N|R)-(\d{4})-(\d{2})-(\d{2})$/;

function maskPath(field) {
  // Numeric-looking keys like "07" must be backtick-quoted in updateMask.
  if (/^[a-zA-Z_][a-zA-Z_0-9]*$/.test(field)) return field;
  return `\`${String(field).replace(/\\/g, '\\\\').replace(/`/g, '\\`')}\``;
}

const AMMA_ITEMS = [
  'النبأ-40-1.5', 'النازعات-46-1.5', 'عبس-42-1', 'التكوير-29-1', 'الانفطار-19-1',
  'المطففين-36-1', 'الإنشقاق-25-1', 'البروج-22-1', 'الطارق-17-0.5', 'الأعلى-19-0.5',
  'الغاشية-26-1', 'الفجر-30-1', 'البلد-20-1', 'الشمس-15-0.5', 'الليل-21-0.5',
  'الضحى-0-0.5', 'الشرح-0-0.5', 'التين-0-0.5', 'العلق-0-0.5', 'القدر-0-0.5',
  'البينة-0-0.5', 'الزلزلة-0-0.5', 'العاديات-0-0.5', 'القارعة-0-0.5', 'التكاثر-0-0.5',
  'العصر-0-0.33', 'الهمزة-0-0.33', 'الفيل-0-0.34', 'قريش-0-0.33', 'الماعون-0-0.34',
  'الكوثر-0-0.33', 'الكافرون-0-0.33', 'النصر-0-0.34', 'المسد-0-0.33', 'الإخلاص-0-0.33',
  'الفلق-0-0.33', 'الناس-0-0.34',
];
const TABARAK_ITEMS = [
  'الملك-30-2.5', 'القلم-52-2', 'الحاقة-52-2', 'المعارج-44-2', 'نوح-28-1.5',
  'الجن-28-2', 'المزمل-20-1.5', 'المدثر-56-2', 'القيامة-40-1', 'الإنسان-31-2',
  'المرسلات-50-1.5',
];

const dryRun = process.argv.includes('--dry-run') || !process.argv.includes('--apply');
const concurrency = Number(process.env.CONCURRENCY || 8);

function enc(pathParts) {
  return pathParts.map(encodeURIComponent).join('/');
}

function fromFirestoreValue(v) {
  if (v == null) return null;
  if ('stringValue' in v) return v.stringValue;
  if ('integerValue' in v) return Number(v.integerValue);
  if ('doubleValue' in v) return Number(v.doubleValue);
  if ('booleanValue' in v) return v.booleanValue;
  if ('nullValue' in v) return null;
  if ('arrayValue' in v) {
    return (v.arrayValue.values || []).map(fromFirestoreValue);
  }
  if ('mapValue' in v) {
    const out = {};
    const fields = v.mapValue.fields || {};
    for (const [k, val] of Object.entries(fields)) out[k] = fromFirestoreValue(val);
    return out;
  }
  return null;
}

function docFields(doc) {
  const out = {};
  const fields = doc.fields || {};
  for (const [k, v] of Object.entries(fields)) out[k] = fromFirestoreValue(v);
  return out;
}

function toFirestoreValue(val) {
  if (val === null) return { nullValue: null };
  if (typeof val === 'string') return { stringValue: val };
  if (typeof val === 'boolean') return { booleanValue: val };
  if (typeof val === 'number') {
    return Number.isInteger(val) ? { integerValue: String(val) } : { doubleValue: val };
  }
  throw new Error(`Unsupported value type: ${typeof val}`);
}

async function listAll(collectionPath, idToken = null) {
  const docs = [];
  let pageToken = '';
  for (;;) {
    const url = new URL(`${BASE}/${enc(collectionPath.split('/'))}`);
    url.searchParams.set('pageSize', '300');
    if (pageToken) url.searchParams.set('pageToken', pageToken);
    const headers = {};
    if (idToken) headers.Authorization = `Bearer ${idToken}`;
    const res = await fetch(url, { headers });
    if (!res.ok) {
      const text = await res.text();
      throw new Error(`LIST ${collectionPath} -> ${res.status} ${text}`);
    }
    const data = await res.json();
    for (const doc of data.documents || []) docs.push(doc);
    pageToken = data.nextPageToken || '';
    if (!pageToken) break;
  }
  return docs;
}

async function getDoc(docPath, idToken = null) {
  const url = `${BASE}/${enc(docPath.split('/'))}`;
  const headers = {};
  if (idToken) headers.Authorization = `Bearer ${idToken}`;
  const res = await fetch(url, { headers });
  if (res.status === 404) return null;
  if (!res.ok) {
    const text = await res.text();
    throw new Error(`GET ${docPath} -> ${res.status} ${text}`);
  }
  return res.json();
}

async function patchDoc(docPath, fields, updateMaskFields, idToken) {
  const url = new URL(`${BASE}/${enc(docPath.split('/'))}`);
  for (const f of updateMaskFields) {
    url.searchParams.append('updateMask.fieldPaths', maskPath(f));
  }
  const body = { fields: {} };
  for (const [k, v] of Object.entries(fields)) {
    body.fields[k] = toFirestoreValue(v);
  }
  // FieldValue.delete() for null sentinels
  for (const [k, v] of Object.entries(fields)) {
    if (v === undefined) delete body.fields[k];
  }
  const res = await fetch(url, {
    method: 'PATCH',
    headers: {
      Authorization: `Bearer ${idToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(body),
  });
  if (!res.ok) {
    const text = await res.text();
    throw new Error(`PATCH ${docPath} -> ${res.status} ${text}`);
  }
  return res.json();
}

async function deleteFields(docPath, fieldPaths, idToken) {
  const url = new URL(`${BASE}/${enc(docPath.split('/'))}`);
  for (const f of fieldPaths) {
    url.searchParams.append('updateMask.fieldPaths', maskPath(f));
  }
  const res = await fetch(url, {
    method: 'PATCH',
    headers: {
      Authorization: `Bearer ${idToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ fields: {} }),
  });
  if (!res.ok) {
    const text = await res.text();
    throw new Error(`DELETE_FIELDS ${docPath} -> ${res.status} ${text}`);
  }
}

async function mapPool(items, limit, fn) {
  const results = new Array(items.length);
  let i = 0;
  async function worker() {
    while (i < items.length) {
      const idx = i++;
      results[idx] = await fn(items[idx], idx);
    }
  }
  await Promise.all(Array.from({ length: Math.min(limit, items.length) }, () => worker()));
  return results;
}

function parseSurahItems(items) {
  return items.map((item) => {
    const parts = item.split('-');
    return { name: parts[0], ayahs: Number(parts[1]), pages: Number(parts[2]) };
  });
}
const AMMA = parseSurahItems(AMMA_ITEMS);
const TABARAK = parseSurahItems(TABARAK_ITEMS);

function studyEntries(raw) {
  if (Array.isArray(raw)) return raw.map(String);
  if (typeof raw === 'string') return raw.split(',').filter(Boolean);
  return [];
}

/** Same rules as Dart getGroupedCounts, filtered to YEAR/MONTH. */
function countJulyFromParts(partsPages) {
  let n = 0;
  let r = 0;

  for (const { partId, pages } of partsPages) {
    for (const [pageId, pageData] of Object.entries(pages)) {
      const entries = studyEntries(pageData.studyHistory);
      if (partId === 'AMMA' || partId === 'TABARAK') {
        const catalog = partId === 'AMMA' ? AMMA : TABARAK;
        const match = catalog.find((s) => s.name === pageId);
        if (!match) continue;
        const toAya = Number(pageData.toAya ?? NaN);
        if (toAya !== match.ayahs) continue;
        const pageNumber = Number(pageData.pagenumber ?? match.pages ?? 0);
        if (!pageNumber) continue;
        for (const entry of entries) {
          const m = entry.match(HISTORY_RE);
          if (!m) continue;
          if (m[2] !== YEAR || m[3] !== MONTH) continue;
          if (m[1] === 'N') n += pageNumber;
          else if (m[1] === 'R') r += pageNumber;
        }
      } else {
        for (const entry of entries) {
          const m = entry.match(HISTORY_RE);
          if (!m) continue;
          if (m[2] !== YEAR || m[3] !== MONTH) continue;
          if (m[1] === 'N') n += 1;
          else if (m[1] === 'R') r += 1;
        }
      }
    }
  }
  return { n, r };
}

function keepAttendanceSegments(existingMonthValue) {
  if (!existingMonthValue) return [];
  return String(existingMonthValue)
    .split(',')
    .filter((part) => {
      if (!part) return false;
      const prefix = part.split('-')[0];
      return prefix === 'P' || prefix === 'A';
    });
}

function formatLevel(prefix, value) {
  if (!(value > 0)) return null;
  const rounded = Math.round(value * 1000) / 1000;
  if (Number.isInteger(rounded)) return `${prefix}-${rounded}`;
  return `${prefix}-${rounded}`;
}

/** Build month string from pages (N/R) + daily attendance (P/A). */
function buildJulyRecapFromSources(n, r, present, absent) {
  const segments = [];
  const nSeg = formatLevel('N', n);
  const rSeg = formatLevel('R', r);
  if (nSeg) segments.push(nSeg);
  if (rSeg) segments.push(rSeg);
  if (present > 0) segments.push(`P-${present}`);
  if (absent > 0) segments.push(`A-${absent}`);
  return segments.join(',');
}

/** Count P/A for MONTH from attendance/{YEAR} day-month keys like "4-7". */
function countAttendanceForJuly(attendanceYearMap) {
  let present = 0;
  let absent = 0;
  if (!attendanceYearMap || typeof attendanceYearMap !== 'object') {
    return { present, absent };
  }
  for (const [dayMonthKey, value] of Object.entries(attendanceYearMap)) {
    const parts = String(dayMonthKey).split('-');
    if (parts.length !== 2) continue;
    const recordMonth = Number(parts[1]);
    if (recordMonth !== Number(MONTH)) continue;
    const isPresent = value === true || String(value).toLowerCase() === 'true';
    if (isPresent) present++;
    else absent++;
  }
  return { present, absent };
}

async function signInDirector() {
  const username = process.env.DIRECTOR_USER || 'guest';
  const password = process.env.DIRECTOR_PASS || 'guest';
  const signRes = await fetch(
    'https://us-central1-flutterdour.cloudfunctions.net/signInWithRole',
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        data: { role: 'director', username, password, branch: '' },
      }),
    },
  );
  const signJson = await signRes.json();
  const customToken = signJson?.result?.token;
  if (!customToken) throw new Error(`signInWithRole failed: ${JSON.stringify(signJson)}`);

  const idRes = await fetch(
    `https://identitytoolkit.googleapis.com/v1/accounts:signInWithCustomToken?key=${API_KEY}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ token: customToken, returnSecureToken: true }),
    },
  );
  const idJson = await idRes.json();
  if (!idJson.idToken) throw new Error(`customToken exchange failed: ${JSON.stringify(idJson)}`);
  return idJson.idToken;
}

async function loadStudentPartsPages(branch, section, studentId) {
  const parts = await listAll(`branches/${branch}/sections/${section}/students/${studentId}/parts`);
  const partsPages = [];
  for (const partDoc of parts) {
    const partId = partDoc.name.split('/').pop();
    const pagesDocs = await listAll(
      `branches/${branch}/sections/${section}/students/${studentId}/parts/${partId}/pages`,
    );
    const pages = {};
    for (const pageDoc of pagesDocs) {
      const pageId = pageDoc.name.split('/').pop();
      pages[pageId] = docFields(pageDoc);
    }
    partsPages.push({ partId, pages });
  }
  return partsPages;
}

async function main() {
  console.log(`Mode: ${dryRun ? 'DRY-RUN (no writes)' : 'APPLY (write recap only)'}`);
  console.log(`Target: recap/${YEAR} field ${MONTH}`);
  console.log('Sources: pages → N/R, attendance/{year} → P/A (teacher daily records)');

  const idToken = dryRun ? null : await signInDirector();
  if (!dryRun) console.log('Authenticated as director for writes');

  const branches = await listAll('branches');
  console.log(`Branches: ${branches.length}`);

  const stats = {
    students: 0,
    withJulyPages: 0,
    withJulyAttendance: 0,
    changed: 0,
    unchanged: 0,
    cleared: 0,
    written: 0,
    errors: 0,
  };
  const samples = [];

  for (const branchDoc of branches) {
    const branch = decodeURIComponent(branchDoc.name.split('/').pop());
    const sections = await listAll(`branches/${branch}/sections`);
    console.log(`\n=== Branch: ${branch} (${sections.length} sections) ===`);

    for (const sectionDoc of sections) {
      const section = decodeURIComponent(sectionDoc.name.split('/').pop());
      const students = await listAll(`branches/${branch}/sections/${section}/students`);
      console.log(`  Section: ${section} — ${students.length} students`);

      await mapPool(students, concurrency, async (studentDoc) => {
        const studentId = decodeURIComponent(studentDoc.name.split('/').pop());
        const studentFields = docFields(studentDoc);
        const studentName = studentFields.name || studentId;
        stats.students++;

        try {
          const partsPages = await loadStudentPartsPages(branch, section, studentId);
          const { n, r } = countJulyFromParts(partsPages);
          if (n > 0 || r > 0) stats.withJulyPages++;

          const attendancePath =
            `branches/${branch}/sections/${section}/students/${studentId}/attendance/${YEAR}`;
          const attendanceDoc = await getDoc(attendancePath);
          const attendanceMap = attendanceDoc ? docFields(attendanceDoc) : {};
          const { present, absent } = countAttendanceForJuly(attendanceMap);
          if (present > 0 || absent > 0) {
            stats.withJulyAttendance = (stats.withJulyAttendance || 0) + 1;
          }

          const recapPath = `branches/${branch}/sections/${section}/students/${studentId}/recap/${YEAR}`;
          const recapDoc = await getDoc(recapPath);
          const existing = recapDoc ? docFields(recapDoc) : {};
          const existingJuly =
            existing[MONTH] != null
              ? String(existing[MONTH])
              : existing['7'] != null
                ? String(existing['7'])
                : '';

          // Source of truth: pages → N/R, teacher daily attendance → P/A
          const nextJuly = buildJulyRecapFromSources(n, r, present, absent);
          const changed = nextJuly !== existingJuly;

          if (!changed) {
            stats.unchanged++;
            return;
          }

          stats.changed++;
          if (!nextJuly && existingJuly) stats.cleared++;

          if (samples.length < 25) {
            samples.push({
              branch,
              section,
              student: studentName,
              before: existingJuly || '(empty)',
              after: nextJuly || '(delete)',
              n,
              r,
              present,
              absent,
            });
          }

          if (dryRun) return;

          if (!nextJuly) {
            // Delete July field(s) only.
            const toDelete = [];
            if (existing[MONTH] != null) toDelete.push(MONTH);
            if (existing['7'] != null) toDelete.push('7');
            if (toDelete.length) {
              await deleteFields(recapPath, toDelete, idToken);
              stats.written++;
            }
          } else {
            const fields = { [MONTH]: nextJuly };
            const mask = [MONTH];
            if (existing['7'] != null) {
              // remove legacy unpadded key by including it in mask without value
              mask.push('7');
            }
            // If recap doc doesn't exist, PATCH creates it when using updateMask... 
            // For missing doc, use PATCH without currentDocument precondition — REST creates.
            const url = new URL(`${BASE}/${enc(recapPath.split('/'))}`);
            for (const f of mask) {
              url.searchParams.append('updateMask.fieldPaths', maskPath(f));
            }
            const bodyFields = { [MONTH]: toFirestoreValue(nextJuly) };
            // Omitting '7' while in updateMask deletes it.
            const res = await fetch(url, {
              method: 'PATCH',
              headers: {
                Authorization: `Bearer ${idToken}`,
                'Content-Type': 'application/json',
              },
              body: JSON.stringify({ fields: bodyFields }),
            });
            if (!res.ok) {
              const text = await res.text();
              throw new Error(`PATCH ${recapPath}: ${res.status} ${text}`);
            }
            stats.written++;
          }
        } catch (e) {
          stats.errors++;
          console.error(`  ERROR ${branch}/${section}/${studentName}: ${e.message}`);
        }
      });

      // gentle pacing between sections
      await sleep(50);
    }
  }

  console.log('\n========== SUMMARY ==========');
  console.log(stats);
  console.log('\nSample changes:');
  for (const s of samples) {
    console.log(
      `- [${s.branch} / ${s.section}] ${s.student}: N=${s.n} R=${s.r} P=${s.present} A=${s.absent}\n    before: ${s.before}\n    after:  ${s.after}`,
    );
  }
  if (dryRun) {
    console.log('\nDry-run only. Re-run with --apply to write recap updates.');
  } else {
    console.log('\nDone. Pages were not modified.');
  }
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
