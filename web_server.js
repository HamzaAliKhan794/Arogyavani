const http = require('http');
const fs = require('fs');
const path = require('path');
const https = require('https');
const os = require('os');

const PORT = process.env.PORT || 8080;
const PUBLIC_DIR = path.join(__dirname, 'build', 'web');

// Load GEMINI_API_KEY from env, local gemini_config.json, or sibling gitignored ../backend/.env (NO hardcoded key in repo!)
let GEMINI_API_KEY = process.env.GEMINI_API_KEY || "";
const configPath = path.join(__dirname, 'gemini_config.json');
if (!GEMINI_API_KEY && fs.existsSync(configPath)) {
  try {
    const cfg = JSON.parse(fs.readFileSync(configPath, 'utf8'));
    if (cfg.apiKey) GEMINI_API_KEY = cfg.apiKey;
  } catch (_) {}
}
if (!GEMINI_API_KEY) {
  const backendEnvPath = path.join(__dirname, '..', 'backend', '.env');
  if (fs.existsSync(backendEnvPath)) {
    try {
      const envText = fs.readFileSync(backendEnvPath, 'utf8');
      const m = envText.match(/^GEMINI_API_KEY\s*=\s*["']?([^"'\r\n]+)["']?/m);
      if (m && m[1]) GEMINI_API_KEY = m[1].trim();
    } catch (_) {}
  }
}
if (!GEMINI_API_KEY) {
  console.warn("[MediAssist] WARNING: GEMINI_API_KEY is not set in env, gemini_config.json, or ../backend/.env.");
}

const GEMINI_MODEL = process.env.GEMINI_MODEL || "gemini-3.5-flash-lite";
const GEMINI_FALLBACK_MODEL = "gemini-3.1-flash-lite";

const MIME_TYPES = {
  '.html': 'text/html',
  '.js': 'text/javascript',
  '.css': 'text/css',
  '.json': 'application/json',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.gif': 'image/gif',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.wasm': 'application/wasm',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2'
};

function callGeminiPartsModel(model, parts, responseMimeType, callback) {
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${GEMINI_API_KEY}`;
  const bodyObj = { contents: [{ parts: parts }] };
  if (responseMimeType) {
    bodyObj.generationConfig = { responseMimeType: responseMimeType };
  }
  const payload = JSON.stringify(bodyObj);

  let finished = false;
  const finish = (err, data) => {
    if (finished) return;
    finished = true;
    callback(err, data);
  };

  console.log(`Sending request to Gemini model: ${model}`);
  const req = https.request(url, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Content-Length': Buffer.byteLength(payload)
    }
  }, (res) => {
    let body = '';
    res.on('data', chunk => body += chunk);
    res.on('end', () => {
      console.log(`Gemini (${model}) Status Code:`, res.statusCode);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        console.error(`Gemini (${model}) Error Body:`, body);
        finish(new Error(`Gemini API returned status ${res.statusCode}`));
        return;
      }
      try {
        const json = JSON.parse(body);
        const text = json.candidates && json.candidates[0] && json.candidates[0].content && json.candidates[0].content.parts[0].text;
        finish(null, text || '');
      } catch (err) {
        finish(err);
      }
    });
  });

  req.setTimeout(18000, () => {
    req.destroy(new Error(`Gemini (${model}) timed out after 18s`));
  });

  req.on('error', err => {
    console.error(`Gemini (${model}) Request Error:`, err.message);
    finish(err);
  });
  req.write(payload);
  req.end();
}

function callGeminiModel(model, promptText, callback) {
  callGeminiPartsModel(model, [{ text: promptText }], "application/json", callback);
}

function callGemini(promptText, callback) {
  callGeminiModel(GEMINI_MODEL, promptText, (err, text) => {
    if (!err && text) return callback(null, text);
    console.warn(`Primary model ${GEMINI_MODEL} failed (${err && err.message}). Falling back to ${GEMINI_FALLBACK_MODEL}...`);
    callGeminiModel(GEMINI_FALLBACK_MODEL, promptText, callback);
  });
}

function callGeminiAudio(base64Audio, mimeType, callback) {
  const parts = [
    { text: "Transcribe the spoken words accurately in plain text. If Hindi or Hinglish is spoken, transcribe naturally. Return ONLY the spoken transcript text with no extra commentary." },
    { inlineData: { mimeType: mimeType || "audio/webm", data: base64Audio } }
  ];
  callGeminiPartsModel(GEMINI_MODEL, parts, null, (err, text) => {
    if (!err && text) return callback(null, text);
    console.warn(`Primary audio model ${GEMINI_MODEL} failed (${err && err.message}). Falling back to ${GEMINI_FALLBACK_MODEL}...`);
    callGeminiPartsModel(GEMINI_FALLBACK_MODEL, parts, null, callback);
  });
}

const server = http.createServer((req, res) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', '*');
  res.setHeader('Cache-Control', 'no-store, no-cache, must-revalidate, proxy-revalidate');
  res.setHeader('Pragma', 'no-cache');
  res.setHeader('Expires', '0');

  if (req.method === 'OPTIONS') {
    res.writeHead(200);
    res.end();
    return;
  }

  // Gemini Vision OCR endpoint for uploaded prescriptions & lab reports
  if (req.url === '/api/gemini-parse-document' && req.method === 'POST') {
    let body = '';
    req.on('data', chunk => body += chunk);
    req.on('end', () => {
      try {
        const data = JSON.parse(body || '{}');
        const fileBase64 = (data.fileBase64 || '').toString();
        const mimeType = (data.mimeType || 'image/jpeg').toString();
        const fileName = (data.fileName || 'document').toString();
        if (!fileBase64) {
          res.writeHead(400, { 'Content-Type': 'application/json' });
          res.end(JSON.stringify({ error: 'Missing fileBase64' }));
          return;
        }
        const prompt = `You are a clinical document OCR assistant for MediAssist.
Inspect this uploaded medical document ("${fileName}") carefully and extract structured information.
Respond ONLY with valid JSON with these exact keys:
{
  "documentType": "lab_report | prescription | discharge_summary | scan_or_xray | other",
  "title": "Concise document title",
  "doctorOrLab": "Doctor name or Lab name if visible, else ''",
  "hospitalOrClinic": "Hospital or clinic name if visible, else ''",
  "diagnosis": "Primary diagnosis or impression if visible, else ''",
  "summary": "2-3 sentence plain clinical summary of the findings on the page",
  "medications": [
    { "name": "Medicine name", "dosage": "e.g. 500mg", "frequency": "e.g. 1-0-1", "duration": "e.g. 5 days" }
  ],
  "labParameters": [
    { "name": "Test name", "value": "numeric/text value", "unit": "e.g. mg/dL", "referenceRange": "e.g. 70-100", "isAbnormal": false }
  ]
}`;
        const parts = [
          { text: prompt },
          { inlineData: { mimeType: mimeType, data: fileBase64 } }
        ];
        callGeminiPartsModel(GEMINI_MODEL, parts, "application/json", (err, text) => {
          if (!err && text) {
            res.writeHead(200, { 'Content-Type': 'application/json' });
            res.end(JSON.stringify({ result: text }));
            return;
          }
          callGeminiPartsModel(GEMINI_FALLBACK_MODEL, parts, "application/json", (err2, text2) => {
            if (err2) {
              res.writeHead(500, { 'Content-Type': 'application/json' });
              res.end(JSON.stringify({ error: err2.message }));
              return;
            }
            res.writeHead(200, { 'Content-Type': 'application/json' });
            res.end(JSON.stringify({ result: text2 || '{}' }));
          });
        });
      } catch (err) {
        res.writeHead(400, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ error: 'Invalid JSON' }));
      }
    });
    return;
  }

  // Gemini AI Health Q&A Chat endpoint
  if (req.url === '/api/gemini-chat' && req.method === 'POST') {
    let body = '';
    req.on('data', chunk => body += chunk);
    req.on('end', () => {
      try {
        const data = JSON.parse(body || '{}');
        const question = (data.question || '').toString().trim();
        const lang = (data.language || 'English').toString();
        if (!question) {
          res.writeHead(400, { 'Content-Type': 'application/json' });
          res.end(JSON.stringify({ error: 'Missing question' }));
          return;
        }
        const prompt = `You are MediAssist, a helpful, concise, safety-first healthcare information assistant.
Respond in ${lang}. Give practical general health guidance in 3-5 short sentences or bullet points. Do NOT diagnose definitively or prescribe prescription-only doses. Always note when to consult a doctor or seek urgent care for red flags.
Patient question: "${question}"`;
        const parts = [{ text: prompt }];
        callGeminiPartsModel(GEMINI_MODEL, parts, null, (err, reply) => {
          if (!err && reply) {
            res.writeHead(200, { 'Content-Type': 'application/json' });
            res.end(JSON.stringify({ reply: reply.trim() }));
            return;
          }
          callGeminiPartsModel(GEMINI_FALLBACK_MODEL, parts, null, (err2, reply2) => {
            if (err2) {
              res.writeHead(500, { 'Content-Type': 'application/json' });
              res.end(JSON.stringify({ error: err2.message }));
              return;
            }
            res.writeHead(200, { 'Content-Type': 'application/json' });
            res.end(JSON.stringify({ reply: (reply2 || '').trim() }));
          });
        });
      } catch (err) {
        res.writeHead(400, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ error: 'Invalid JSON' }));
      }
    });
    return;
  }

  // Gemini AI audio transcription endpoint (fallback for Whisper/Web Speech)
  if (req.url === '/api/gemini-transcribe' && req.method === 'POST') {
    let body = '';
    req.on('data', chunk => body += chunk);
    req.on('end', () => {
      try {
        const data = JSON.parse(body || '{}');
        const audioBase64 = data.audioBase64 || '';
        const mimeType = data.mimeType || 'audio/webm';
        if (!audioBase64) {
          res.writeHead(400, { 'Content-Type': 'application/json' });
          res.end(JSON.stringify({ error: 'Missing audioBase64' }));
          return;
        }
        callGeminiAudio(audioBase64, mimeType, (err, transcript) => {
          if (err) {
            res.writeHead(500, { 'Content-Type': 'application/json' });
            res.end(JSON.stringify({ error: err.message }));
            return;
          }
          res.writeHead(200, { 'Content-Type': 'application/json' });
          res.end(JSON.stringify({ transcript: transcript.trim() }));
        });
      } catch (err) {
        res.writeHead(400, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ error: 'Invalid JSON' }));
      }
    });
    return;
  }

  // Gemini AI endpoint
  if (req.url === '/api/gemini-extract' && req.method === 'POST') {
    let body = '';
    req.on('data', chunk => body += chunk);
    req.on('end', () => {
      try {
        console.log("--> Received /api/gemini-extract request:", body);
        const data = JSON.parse(body || '{}');
        const userSpeech = data.speech || '';
        const prompt = `You are a clinical AI medical scribe for MediAssist.
The patient said: "${userSpeech}"

Respond ONLY with valid JSON with these exact keys:
{
  "spokenName": "Patient name if mentioned, else 'Patient'",
  "age": 25,
  "chiefComplaints": ["complaint 1", "complaint 2"],
  "hpiNarrative": "A structured History of Present Illness narrative based strictly on what the patient said.",
  "provisionalAssessment": "A concise clinical provisional assessment.",
  "recommendedActions": ["action 1", "action 2"],
  "knownAllergies": "Allergies mentioned, or 'No known drug or food allergies.'"
}`;

        callGemini(prompt, (err, resultText) => {
          if (err) {
            res.writeHead(500, { 'Content-Type': 'application/json' });
            res.end(JSON.stringify({ error: err.message }));
            return;
          }
          res.writeHead(200, { 'Content-Type': 'application/json' });
          res.end(JSON.stringify({ result: resultText }));
        });
      } catch (err) {
        res.writeHead(400, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({ error: 'Invalid JSON' }));
      }
    });
    return;
  }

  let reqPath = decodeURI(req.url.split('?')[0]);
  if (reqPath === '/') reqPath = '/index.html';

  let filePath = path.join(PUBLIC_DIR, reqPath);

  if (!fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) {
    filePath = path.join(PUBLIC_DIR, 'index.html');
  }

  const ext = path.extname(filePath).toLowerCase();
  const contentType = MIME_TYPES[ext] || 'application/octet-stream';

  fs.readFile(filePath, (err, content) => {
    if (err) {
      res.writeHead(500);
      res.end(`Server Error: ${err.code}`);
      return;
    }
    res.writeHead(200, { 'Content-Type': contentType });
    res.end(content, 'utf-8');
  });
});

function getLocalIpAddresses() {
  const nets = os.networkInterfaces();
  const ips = [];
  for (const name of Object.keys(nets)) {
    for (const net of nets[name] || []) {
      if (net.family === 'IPv4' && !net.internal && !net.address.startsWith('169.254')) {
        ips.push(net.address);
      }
    }
  }
  return ips;
}

server.listen(PORT, '0.0.0.0', () => {
  console.log(`MediAssist Web Server is live at http://localhost:${PORT}`);
  const ips = getLocalIpAddresses();
  if (ips.length > 0) {
    ips.forEach(ip => console.log(`Local Network: http://${ip}:${PORT}`));
  }
});
