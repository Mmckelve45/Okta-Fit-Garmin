// firebase/agent-api/src/agents/health-report.js
// SSE streaming health report agent with FGA checks, Firestore fetches, and Gemini call.

const { checkHealthPermissions } = require('../fga/checkPermission');
const { getModel } = require('../utils/vertex-ai');
const { firestore } = require('../utils/firestore');
const admin = require('firebase-admin');

// ---------------------------------------------------------------------------
// Constants
// ---------------------------------------------------------------------------

const DATA_TYPES = ['steps', 'sleep', 'heart_rate', 'workouts'];

const CIBA_TIMEOUT_MS = 60_000;
const CIBA_POLL_INTERVAL_MS = 2_000;
const HEARTBEAT_INTERVAL_MS = 15_000;

const HEALTH_REPORT_SYSTEM_PROMPT = `You are a personal health insights assistant for OktaFit. You receive structured health data (steps, sleep, heart rate, workouts) with computed averages and trends. Your job is to provide brief, encouraging, actionable insights for each data section. Respond ONLY with valid JSON — no markdown, no code fences. Use this exact schema:
{
  "summary": "1-2 sentence overall health snapshot",
  "steps": "1-2 sentence insight about step trends" or null if no data,
  "sleep": "1-2 sentence insight about sleep quality" or null if no data,
  "heartRate": "1-2 sentence insight about heart rate" or null if no data,
  "workouts": "1-2 sentence insight about workout activity" or null if no data
}`;

// ---------------------------------------------------------------------------
// Date helpers
// ---------------------------------------------------------------------------

/**
 * Returns { startDate, endDate, yesterday } as YYYY-MM-DD strings.
 * startDate = 30 days before yesterday, endDate = yesterday.
 *
 * If clientReportDate is provided (YYYY-MM-DD from the client's local time),
 * it is used as "yesterday" to avoid UTC vs local-time mismatches near midnight.
 */
function getDateRange(clientReportDate) {
  let yesterday;
  if (clientReportDate && /^\d{4}-\d{2}-\d{2}$/.test(clientReportDate)) {
    yesterday = clientReportDate;
  } else {
    const now = new Date();
    const y = new Date(now);
    y.setDate(now.getDate() - 1);
    yesterday = y.toISOString().slice(0, 10);
  }

  // 30 days before yesterday
  const yDate = new Date(yesterday + 'T00:00:00Z');
  const s = new Date(yDate);
  s.setDate(yDate.getDate() - 29);
  const startDate = s.toISOString().slice(0, 10);

  return {
    startDate,
    endDate: yesterday,
    yesterday,
  };
}

// ---------------------------------------------------------------------------
// Firestore data fetchers
// ---------------------------------------------------------------------------

async function fetchStepsData(firebaseUid, startDate, endDate) {
  // Derive which year/month docs to query from the date range (client-local dates)
  // to avoid UTC vs local-time mismatch when using server's Date.now()
  const startParts = startDate.split('-');
  const endParts = endDate.split('-');
  const months = new Set();
  let y = parseInt(startParts[0], 10);
  let m = parseInt(startParts[1], 10);
  const endY = parseInt(endParts[0], 10);
  const endM = parseInt(endParts[1], 10);
  while (y < endY || (y === endY && m <= endM)) {
    months.add(`${y}-${m}`);
    m++;
    if (m > 12) { m = 1; y++; }
  }

  const userDocRef = firestore.doc(`users/${firebaseUid}`);
  const stepsRef = userDocRef.collection('user_steps');

  const queries = Array.from(months).map(
    (ym) => {
      const [yr, mo] = ym.split('-').map(Number);
      return stepsRef.where('year', '==', yr).where('month', '==', mo).get();
    }
  );
  const snapshots = await Promise.all(queries);

  const result = [];
  for (const snap of snapshots) {
    for (const doc of snap.docs) {
      const { year, month, days } = doc.data();
      if (!Array.isArray(days)) continue;
      for (let dayIndex = 1; dayIndex <= days.length; dayIndex++) {
        // Build date string directly to avoid timezone-dependent Date constructor
        const dateStr = `${year}-${String(month).padStart(2, '0')}-${String(dayIndex).padStart(2, '0')}`;
        if (dateStr >= startDate && dateStr <= endDate) {
          const steps = days[dayIndex - 1];
          if (steps != null && steps > 0) {
            result.push({ date: dateStr, steps });
          }
        }
      }
    }
  }
  result.sort((a, b) => a.date.localeCompare(b.date));
  console.log(`[HealthReport] fetchStepsData: ${result.length} records`);
  return result;
}

async function fetchSleepData(firebaseUid, startDate, endDate) {
  const userRef = firestore.doc(`users/${firebaseUid}`);
  const snap = await firestore
    .collection('user_sleep')
    .where('userRef', '==', userRef)
    .where('date', '>=', startDate)
    .get();

  const result = snap.docs
    .map((d) => d.data())
    .filter((r) => r.date <= endDate)
    .sort((a, b) => a.date.localeCompare(b.date));
  console.log(`[HealthReport] fetchSleepData: ${result.length} records`);
  return result;
}

async function fetchHrData(firebaseUid, startDate, endDate) {
  const userRef = firestore.doc(`users/${firebaseUid}`);
  const snap = await firestore
    .collection('user_heartrate')
    .where('userRef', '==', userRef)
    .where('date', '>=', startDate)
    .get();

  const result = snap.docs
    .map((d) => d.data())
    .filter((r) => r.date <= endDate)
    .sort((a, b) => a.date.localeCompare(b.date));
  console.log(`[HealthReport] fetchHrData: ${result.length} records`);
  return result;
}

async function getCibaPreferences(firebaseUid) {
  const userDoc = await firestore.doc(`users/${firebaseUid}`).get();
  const data = userDoc.data();
  return (data && data.fga_ciba) ? data.fga_ciba : {};
}

// ---------------------------------------------------------------------------
// Structured stats computation
// ---------------------------------------------------------------------------

function avg(arr) {
  if (!arr.length) return 0;
  return arr.reduce((a, b) => a + b, 0) / arr.length;
}

function computeStructuredStats(permittedData, deniedTypes, dateRange) {
  const stats = { deniedTypes };

  // --- Steps ---
  if (permittedData.steps && permittedData.steps.length > 0) {
    const data = permittedData.steps;
    const values = data.map((d) => d.steps);
    const last7 = data.slice(-7).map((d) => d.steps);
    const yesterday = data[data.length - 1];
    const dayBefore = data.length >= 2 ? data[data.length - 2] : null;

    stats.steps = {
      trend: data.map((d) => ({ date: d.date, value: d.steps })),
      avg7d: Math.round(avg(last7)),
      avg30d: Math.round(avg(values)),
      yesterday: yesterday ? yesterday.steps : 0,
      dayOverDay: (yesterday && dayBefore) ? yesterday.steps - dayBefore.steps : null,
      total: values.reduce((a, b) => a + b, 0),
      daysTracked: data.length,
    };
  }

  // --- Sleep ---
  if (permittedData.sleep && permittedData.sleep.length > 0) {
    const data = permittedData.sleep;
    const last7 = data.slice(-7);
    const lastNight = data[data.length - 1];
    const nightBefore = data.length >= 2 ? data[data.length - 2] : null;

    const avgFields = (arr) => ({
      total: Math.round(avg(arr.map((d) => d.totalMinutes || 0))),
      deep: Math.round(avg(arr.map((d) => d.deepMinutes || 0))),
      rem: Math.round(avg(arr.map((d) => d.remMinutes || 0))),
      light: Math.round(avg(arr.map((d) => d.lightMinutes || 0))),
    });

    stats.sleep = {
      trend: data.map((d) => ({
        date: d.date,
        total: d.totalMinutes || 0,
        deep: d.deepMinutes || 0,
        rem: d.remMinutes || 0,
        light: d.lightMinutes || 0,
      })),
      avg7d: avgFields(last7),
      avg30d: avgFields(data),
      lastNight: {
        total: lastNight.totalMinutes || 0,
        deep: lastNight.deepMinutes || 0,
        rem: lastNight.remMinutes || 0,
        light: lastNight.lightMinutes || 0,
      },
      dayOverDay: (lastNight && nightBefore)
        ? (lastNight.totalMinutes || 0) - (nightBefore.totalMinutes || 0)
        : null,
      daysTracked: data.length,
    };
  }

  // --- Heart Rate ---
  if (permittedData.heart_rate && permittedData.heart_rate.length > 0) {
    const data = permittedData.heart_rate;
    const last7 = data.slice(-7);
    const latest = data[data.length - 1];
    const prev = data.length >= 2 ? data[data.length - 2] : null;

    const avgHrFields = (arr) => ({
      avg: Math.round(avg(arr.map((d) => d.avgHR || 0).filter(Boolean))),
      resting: Math.round(avg(arr.map((d) => d.restingHR || 0).filter(Boolean))),
    });

    stats.heartRate = {
      trend: data.map((d) => ({
        date: d.date,
        avg: d.avgHR || 0,
        resting: d.restingHR || 0,
      })),
      avg7d: avgHrFields(last7),
      avg30d: avgHrFields(data),
      latest: {
        avg: latest.avgHR || 0,
        resting: latest.restingHR || 0,
        min: latest.minHR || 0,
        max: latest.maxHR || 0,
        hrv: latest.hrvSDNN || 0,
      },
      dayOverDay: (latest && prev && latest.restingHR && prev.restingHR)
        ? Math.round(latest.restingHR - prev.restingHR)
        : null,
      daysTracked: data.length,
    };
  }

  // --- Workouts ---
  if (permittedData.workouts && permittedData.workouts.length > 0) {
    const data = permittedData.workouts;
    const last7 = data.slice(-7);
    const workoutDays = data.filter((d) => (d.durationMinutes || 0) > 0);
    const yesterdayEntry = data[data.length - 1];

    stats.workouts = {
      trend: data.map((d) => ({
        date: d.date,
        calories: d.activeEnergyBurned || 0,
        minutes: d.durationMinutes || 0,
        type: d.workoutType || 'unknown',
      })),
      yesterday: Math.round(yesterdayEntry ? (yesterdayEntry.activeEnergyBurned || 0) : 0),
      activeDays: data.length,
      workoutDays: workoutDays.length,
      totalCalories: Math.round(data.reduce((s, d) => s + (d.activeEnergyBurned || 0), 0)),
      totalMinutes: Math.round(workoutDays.reduce((s, d) => s + (d.durationMinutes || 0), 0)),
      avg7d: {
        calories: Math.round(avg(last7.map((d) => d.activeEnergyBurned || 0))),
        minutes: Math.round(avg(last7.filter((d) => (d.durationMinutes || 0) > 0).map((d) => d.durationMinutes))),
      },
      avgCaloriesPerDay: Math.round(avg(data.map((d) => d.activeEnergyBurned || 0))),
    };
  }

  return stats;
}

// ---------------------------------------------------------------------------
// CIBA approval (Auth0 AI SDK + Firestore fallback)
// Uses auth0 AuthenticationClient (from @auth0/ai dependency) for CIBA protocol,
// with Firestore-based in-app approval as fallback when CIBA creds aren't configured.
// ---------------------------------------------------------------------------

const { AuthenticationClient } = require('auth0');

const AUTH0_DOMAIN = process.env.AUTH0_DOMAIN || 'mattmckelvey.us.auth0.com';
const AUTH0_CIBA_CLIENT_ID = process.env.AUTH0_CIBA_CLIENT_ID || '';
const AUTH0_CIBA_CLIENT_SECRET = process.env.AUTH0_CIBA_CLIENT_SECRET || '';

// Initialize Auth0 AuthenticationClient for CIBA (backchannel authorization)
let cibaClient = null;
function getCibaClient() {
  if (cibaClient) return cibaClient;
  if (!AUTH0_CIBA_CLIENT_ID || !AUTH0_CIBA_CLIENT_SECRET) return null;
  cibaClient = new AuthenticationClient({
    domain: AUTH0_DOMAIN,
    clientId: AUTH0_CIBA_CLIENT_ID,
    clientSecret: AUTH0_CIBA_CLIENT_SECRET,
  });
  return cibaClient;
}

const DATA_TYPE_DISPLAY_NAMES = {
  steps: 'Step count',
  sleep: 'Sleep',
  heart_rate: 'Heart rate',
  workouts: 'Workout',
};

async function requestFirestoreCibaApproval(firebaseUid, dataType, emit) {
  const userDoc = await firestore.doc(`users/${firebaseUid}`).get();
  const fcmToken = (userDoc.data() && (userDoc.data().fcmToken || userDoc.data().ff_push_notification_token)) || null;

  const approvalRef = firestore
    .doc(`users/${firebaseUid}`)
    .collection('ciba_approvals')
    .doc(dataType);

  await approvalRef.set({
    status: 'pending',
    dataType,
    requestedAt: admin.firestore.FieldValue.serverTimestamp(),
    expiresAt: Date.now() + CIBA_TIMEOUT_MS,
  });

  if (fcmToken) {
    try {
      const dataTypeName = DATA_TYPE_DISPLAY_NAMES[dataType] || dataType;
      await admin.messaging().send({
        token: fcmToken,
        notification: {
          title: 'OktaFit AI Request',
          body: `${dataTypeName} access needed for your health report. Open OktaFit to approve or deny.`,
        },
        data: { type: 'ciba_approval', dataType, firebaseUid },
      });
      emit({ type: 'step', message: `${dataType}: Push notification sent \u2014 waiting for approval...`, status: 'pending' });
    } catch (fcmError) {
      console.warn('FCM send failed (non-fatal):', fcmError.message);
      emit({ type: 'step', message: `${dataType}: Waiting for in-app approval...`, status: 'pending' });
    }
  } else {
    emit({ type: 'step', message: `${dataType}: No push token \u2014 waiting for in-app approval...`, status: 'pending' });
  }

  const hb = setInterval(() => emit({ type: 'ping' }), HEARTBEAT_INTERVAL_MS);
  const deadline = Date.now() + CIBA_TIMEOUT_MS;
  let approved = false;

  while (Date.now() < deadline) {
    await new Promise((resolve) => setTimeout(resolve, CIBA_POLL_INTERVAL_MS));
    const snap = await approvalRef.get();
    const status = snap.data() && snap.data().status;
    if (status === 'approved') { approved = true; break; }
    if (status === 'denied') { break; }
  }

  clearInterval(hb);
  if (!approved) {
    await approvalRef.set({ status: 'timed_out' }, { merge: true }).catch(() => {});
  }
  return approved;
}

async function requestCibaApprovalWithFallback(auth0Sub, firebaseUid, dataType, emit) {
  const client = getCibaClient();
  if (!client) {
    return requestFirestoreCibaApproval(firebaseUid, dataType, emit);
  }

  let authReqId;
  let bindingMessage;

  // ── Initiate CIBA request via Auth0 SDK ──
  try {
    const dataTypeName = DATA_TYPE_DISPLAY_NAMES[dataType] || dataType;
    bindingMessage = `OktaFit AI requests access to your ${dataTypeName} data`;

    const bcResponse = await client.backchannel.authorize({
      scope: 'openid',
      binding_message: bindingMessage,
      login_hint: JSON.stringify({ format: 'iss_sub', iss: `https://${AUTH0_DOMAIN}/`, sub: auth0Sub }),
    });

    authReqId = bcResponse.auth_req_id;
    if (!authReqId) {
      console.warn('Auth0 CIBA response missing auth_req_id, falling back to Firestore');
      return requestFirestoreCibaApproval(firebaseUid, dataType, emit);
    }
  } catch (err) {
    console.warn('Auth0 CIBA authorize failed, falling back to Firestore:', err.message || err);
    return requestFirestoreCibaApproval(firebaseUid, dataType, emit);
  }

  // ── Track approval in Firestore (for in-app UI) ──
  const approvalRef = firestore
    .doc(`users/${firebaseUid}`)
    .collection('ciba_approvals')
    .doc(dataType);

  await approvalRef.set({
    status: 'pending',
    dataType,
    authReqId,
    bindingMessage,
    requestedAt: admin.firestore.FieldValue.serverTimestamp(),
    expiresAt: Date.now() + CIBA_TIMEOUT_MS,
  });

  const userDoc = await firestore.doc(`users/${firebaseUid}`).get();
  const fcmToken = (userDoc.data() && (userDoc.data().fcmToken || userDoc.data().ff_push_notification_token)) || null;

  if (fcmToken) {
    try {
      const dataTypeName = DATA_TYPE_DISPLAY_NAMES[dataType] || dataType;
      await admin.messaging().send({
        token: fcmToken,
        notification: {
          title: 'OktaFit AI Request',
          body: `${dataTypeName} access needed for your health report. Open OktaFit to approve or deny.`,
        },
        data: { type: 'ciba_approval', dataType, firebaseUid, authReqId },
      });
    } catch (fcmError) {
      console.warn('FCM send failed (non-fatal):', fcmError.message);
    }
  }

  emit({
    type: 'step',
    message: `${dataType}: Approval required \u2014 waiting for in-app approval...`,
    status: 'pending',
    authReqId,
    bindingMessage,
  });

  // ── Poll: dual-check Auth0 CIBA grant + Firestore in-app approval ──
  const hb = setInterval(() => emit({ type: 'ping' }), HEARTBEAT_INTERVAL_MS);
  const deadline = Date.now() + CIBA_TIMEOUT_MS;
  let approved = false;

  while (Date.now() < deadline) {
    await new Promise((resolve) => setTimeout(resolve, CIBA_POLL_INTERVAL_MS));

    // Check Firestore for in-app approval/denial
    const snap = await approvalRef.get();
    const status = snap.data() && snap.data().status;
    if (status === 'approved') { approved = true; break; }
    if (status === 'denied') { break; }

    // Poll Auth0 CIBA grant via SDK
    try {
      await client.backchannel.backchannelGrant({ auth_req_id: authReqId });
      // If no error thrown, grant succeeded
      approved = true;
      await approvalRef.update({ status: 'approved' });
      break;
    } catch (pollErr) {
      // authorization_pending and slow_down are expected while waiting
      if (pollErr.error === 'access_denied') {
        await approvalRef.update({ status: 'denied' });
        break;
      }
      if (pollErr.error !== 'authorization_pending' && pollErr.error !== 'slow_down') {
        console.warn('Auth0 CIBA poll error (non-fatal):', pollErr.message || pollErr.error);
      }
    }
  }

  clearInterval(hb);
  if (!approved) {
    await approvalRef.set({ status: 'timed_out' }, { merge: true }).catch(() => {});
  }
  return approved;
}

// ---------------------------------------------------------------------------
// Gemini — insights only (structured JSON)
// ---------------------------------------------------------------------------

function buildInsightsPrompt(stats) {
  const lines = ['Here is the user\'s computed health data for the past 30 days:', ''];

  if (stats.steps) {
    lines.push(`Steps: ${stats.steps.daysTracked} days tracked, yesterday=${stats.steps.yesterday}, 7d avg=${stats.steps.avg7d}, 30d avg=${stats.steps.avg30d}, day-over-day change=${stats.steps.dayOverDay}`);
  }
  if (stats.sleep) {
    lines.push(`Sleep: ${stats.sleep.daysTracked} days tracked, last night total=${stats.sleep.lastNight.total}min (deep=${stats.sleep.lastNight.deep}, REM=${stats.sleep.lastNight.rem}, light=${stats.sleep.lastNight.light}), 7d avg total=${stats.sleep.avg7d.total}min, 30d avg total=${stats.sleep.avg30d.total}min`);
  }
  if (stats.heartRate) {
    lines.push(`Heart Rate: ${stats.heartRate.daysTracked} days tracked, latest resting=${stats.heartRate.latest.resting} avg=${stats.heartRate.latest.avg} min=${stats.heartRate.latest.min} max=${stats.heartRate.latest.max}, 7d avg resting=${stats.heartRate.avg7d.resting}, 30d avg resting=${stats.heartRate.avg30d.resting}`);
  }
  if (stats.workouts) {
    lines.push(`Workouts: ${stats.workouts.activeDays} active days, ${stats.workouts.workoutDays} workout sessions, total calories=${stats.workouts.totalCalories}, total workout minutes=${stats.workouts.totalMinutes}, avg calories/day=${stats.workouts.avgCaloriesPerDay}`);
  }
  if (stats.deniedTypes && stats.deniedTypes.length > 0) {
    lines.push(`Data NOT available: ${stats.deniedTypes.join(', ')}`);
  }

  lines.push('');
  lines.push('Provide brief, encouraging, actionable insights per section. Respond with JSON only.');
  return lines.join('\n');
}

async function callGeminiForInsights(stats) {
  const model = getModel('gemini-2.5-flash', {
    temperature: 0.4,
    topP: 0.8,
    maxOutputTokens: 2048,
    responseMimeType: 'application/json',
  });

  const chat = model.startChat({
    systemInstruction: { role: 'system', parts: [{ text: HEALTH_REPORT_SYSTEM_PROMPT }] },
  });

  const prompt = buildInsightsPrompt(stats);
  console.log(`[HealthReport] callGeminiForInsights: prompt length=${prompt.length} chars`);
  const result = await chat.sendMessage([{ text: prompt }]);
  const text = result.response.candidates[0].content.parts[0].text;
  console.log(`[HealthReport] callGeminiForInsights: response length=${text.length} chars`);

  try {
    return JSON.parse(text);
  } catch (e) {
    console.warn('[HealthReport] Failed to parse Gemini JSON, using raw text');
    return { summary: text, steps: null, sleep: null, heartRate: null, workouts: null };
  }
}

// ---------------------------------------------------------------------------
// SSE emit helper
// ---------------------------------------------------------------------------

function makeEmit(res, getConnected) {
  return function emit(payload) {
    if (!getConnected()) return;
    res.write(`data: ${JSON.stringify(payload)}\n\n`);
  };
}

// ---------------------------------------------------------------------------
// Main handler
// ---------------------------------------------------------------------------

async function generateHealthReport(req, res) {
  res.setHeader('Content-Type', 'text/event-stream');
  res.setHeader('Cache-Control', 'no-cache');
  res.setHeader('Connection', 'keep-alive');
  res.flushHeaders();

  let clientConnected = true;
  req.on('close', () => { clientConnected = false; });

  const emit = makeEmit(res, () => clientConnected);

  const { auth0Sub, firebaseUid } = req.user;
  const workoutsFromBody = (req.body && req.body.healthData && req.body.healthData.workouts) || [];
  const clientReportDate = (req.body && req.body.reportDate) || null;

  console.log(`[HealthReport] Request: userId=${firebaseUid}, auth0Sub=${auth0Sub}, timestamp=${new Date().toISOString()}`);

  try {
    // 1. Check FGA permissions
    emit({ type: 'step', message: 'Checking data access permissions...', status: 'info' });

    let permissions;
    try {
      permissions = await checkHealthPermissions(auth0Sub, DATA_TYPES);
    } catch (fgaErr) {
      console.error('[HealthReport] FGA permission check failed:', fgaErr.message);
      emit({ type: 'error', message: 'Permission check failed: ' + fgaErr.message });
      res.end();
      return;
    }

    // 2. Read CIBA preferences
    let cibaPrefs;
    try {
      cibaPrefs = await getCibaPreferences(firebaseUid);
    } catch (cibaErr) {
      console.warn('[HealthReport] getCibaPreferences failed, defaulting to {}:', cibaErr.message);
      cibaPrefs = {};
    }

    const dateRange = getDateRange(clientReportDate);
    const permittedData = {};
    const deniedTypes = [];

    // 3. For each data type: fetch if permitted, handle CIBA, or deny
    // Helper to fetch data for a given type
    const fetchDataForType = async (dataType) => {
      if (dataType === 'steps') {
        permittedData.steps = await fetchStepsData(firebaseUid, dateRange.startDate, dateRange.endDate);
      } else if (dataType === 'sleep') {
        permittedData.sleep = await fetchSleepData(firebaseUid, dateRange.startDate, dateRange.endDate);
      } else if (dataType === 'heart_rate') {
        permittedData.heart_rate = await fetchHrData(firebaseUid, dateRange.startDate, dateRange.endDate);
      } else if (dataType === 'workouts') {
        const beforeCount = (workoutsFromBody || []).length;
        permittedData.workouts = (workoutsFromBody || [])
          .filter((w) => w.date && w.date >= dateRange.startDate && w.date <= dateRange.endDate)
          .sort((a, b) => (a.date || '').localeCompare(b.date || ''));
        console.log(`[HealthReport] Workouts: ${beforeCount} received, ${permittedData.workouts.length} after filtering to ${dateRange.startDate}..${dateRange.endDate}`);
        if (permittedData.workouts.length > 0) {
          const last = permittedData.workouts[permittedData.workouts.length - 1];
          console.log(`[HealthReport] Last workout date: ${last.date}, calories: ${last.activeEnergyBurned}`);
        }
      }
    };

    for (const dataType of DATA_TYPES) {
      if (!clientConnected) break;

      const allowed = permissions[dataType];
      const cibaRequired = !!cibaPrefs[dataType];

      if (allowed && !cibaRequired) {
        // Permitted and no CIBA — fetch immediately
        emit({ type: 'step', message: `${dataType}: Access granted \u2713`, status: 'granted' });
        try {
          await fetchDataForType(dataType);
        } catch (fetchErr) {
          console.error(`[HealthReport] Fetch failed for ${dataType}:`, fetchErr.message);
          emit({ type: 'step', message: `${dataType}: Data fetch failed \u2014 will note in report`, status: 'error' });
          deniedTypes.push(dataType);
        }
      } else if (allowed && cibaRequired) {
        // Permitted but user requires explicit approval each time
        emit({ type: 'step', message: `${dataType}: Approval required \u2014 requesting your authorization...`, status: 'pending' });
        const approved = await requestCibaApprovalWithFallback(auth0Sub, firebaseUid, dataType, emit);

        if (approved) {
          emit({ type: 'step', message: `${dataType}: Approved \u2713`, status: 'granted' });
          try {
            await fetchDataForType(dataType);
          } catch (fetchErr) {
            console.error(`[HealthReport] Post-CIBA fetch failed for ${dataType}:`, fetchErr.message);
            emit({ type: 'step', message: `${dataType}: Data fetch failed \u2014 will note in report`, status: 'error' });
            deniedTypes.push(dataType);
          }
        } else {
          emit({ type: 'step', message: `${dataType}: Approval denied or timed out \u2717`, status: 'denied' });
          deniedTypes.push(dataType);
        }
      } else {
        // Denied — skip (CIBA only available when allowed=true)
        emit({ type: 'step', message: `${dataType}: Access denied \u2014 will note in report \u2717`, status: 'denied' });
        deniedTypes.push(dataType);
      }
    }

    if (!clientConnected) { res.end(); return; }

    // 4. Compute structured stats
    emit({ type: 'step', message: 'Analyzing your health data...', status: 'info' });
    const stats = computeStructuredStats(permittedData, deniedTypes, dateRange);

    // 5. Send structured data to client immediately
    emit({ type: 'data', stats });

    // 6. Call Gemini for insights
    emit({ type: 'step', message: 'Generating personalized insights...', status: 'info' });

    let insights;
    try {
      insights = await callGeminiForInsights(stats);
    } catch (geminiErr) {
      console.error('[HealthReport] Gemini call failed:', geminiErr.message);
      insights = { summary: 'Unable to generate AI insights at this time.', steps: null, sleep: null, heartRate: null, workouts: null };
    }

    if (!clientConnected) { res.end(); return; }

    // 7. Save report to Firestore before ending stream (so client can read it immediately)
    const reportPayload = {
      generatedAt: admin.firestore.FieldValue.serverTimestamp(),
      reportDate: dateRange.yesterday,
      stats,
      insights,
    };

    try {
      await firestore
        .doc(`users/${firebaseUid}`)
        .collection('health_reports')
        .doc(dateRange.yesterday)
        .set(reportPayload);
    } catch (err) {
      console.error('Failed to save health report to Firestore:', err);
    }

    // 8. Emit insights
    emit({ type: 'insights', insights });

    // 9. End SSE stream
    res.end();

  } catch (err) {
    console.error('[HealthReport] Unhandled error:', err);
    if (clientConnected) {
      emit({ type: 'error', message: err.message ? err.message.slice(0, 300) : 'Report generation failed' });
      res.end();
    }
  }
}

module.exports = { generateHealthReport };
