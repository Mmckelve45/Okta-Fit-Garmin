const { onSchedule } = require("firebase-functions/v2/scheduler");
const admin = require('firebase-admin');
const OpenAI = require('openai');
const { encode } = require('blurhash');
const Jimp = require('jimp');
const { v4: uuidv4 } = require('uuid');
const crypto = require('crypto');

// Firebase Admin already initialized in index.js

const openai = new OpenAI({ apiKey: process.env.OPENAI_API_KEY });
const storage = admin.storage();
const bucketName = process.env.GCS_BUCKET_NAME || 'okta-fit-trd5du.firebasestorage.app';
const bucket = storage.bucket(bucketName);

/**
 * Generate a daily fitness activity with an AI image.
 * Runs daily at 7:00 AM Phoenix time.
 * Writes to: activities collection + posts collection (postType: 'activity')
 */
exports.generateDailyActivity = onSchedule({
  schedule: '0 7 * * *',
  timeZone: 'America/Phoenix',
  memory: '2GiB',
  timeoutSeconds: 540,
}, async () => {
  const db = admin.firestore();
  const { Timestamp } = admin.firestore;
  const now = Timestamp.now();
  const activitiesRef = db.collection('activities');

  // Step 1: Fetch last 10 activities to avoid repetition
  const snapshot = await activitiesRef.orderBy('createdAt', 'desc').limit(10).get();
  const recentActivities = snapshot.docs.map(d => `- ${d.data().activity}`).join('\n');
  const recentMessages = snapshot.docs.map(d => `- ${d.data().message}`).join('\n');

  // Step 2: Use Vertex AI Gemini to generate activity, message, and image prompt
  const { VertexAI } = require('@google-cloud/vertexai');
  const vertexAI = new VertexAI({ project: 'okta-fit-trd5du', location: 'us-central1' });
  const gemModel = vertexAI.getGenerativeModel({
    model: 'gemini-2.0-flash-lite',
    generationConfig: {
      temperature: 0.9,
      topP: 0.8,
      topK: 40,
      maxOutputTokens: 1024,
    },
  });

  const geminiPrompt = `
You are a coach creating fun, beginner-friendly physical challenges for a fitness community.

Each activity should be:
  - Simple enough for beginners
  - Clearly defined (reps, sets, duration)
  - Should not take longer than 5 minutes to complete
  - NOT repetitive — avoid any activity listed below

Each motivational message should be:
  - Short, like a battle cry or command
  - Reflect the mindset of an athlete, coach, army commander, fighter
  - Emphasize discipline, power, endurance, consistency, personal growth
  - Avoid soft or overly positive language
  - Tie into the activity you create
  - Do not reuse or paraphrase any of the recent messages listed below

Recent activities to avoid:
${recentActivities}

Recent messages to avoid:
${recentMessages}

Respond with ONLY valid JSON — no markdown or extra text:
{
  "activity": "<short physical activity>",
  "message": "<short motivational message>",
  "imagePrompt": "<landscape scene matching the activity>"
}
`;

  const geminiResult = await gemModel.generateContent(geminiPrompt);
  const gemCandidate = geminiResult.response.candidates?.[0];
  const gemText = gemCandidate?.content?.parts?.[0]?.text;
  if (!gemText) {
    throw new Error('Gemini returned empty candidates for daily activity');
  }
  let jsonText = gemText.trim();
  if (jsonText.startsWith('```')) {
    jsonText = jsonText.replace(/^```(?:json)?\n?/, '').replace(/```$/, '').trim();
  }

  let data;
  try {
    data = JSON.parse(jsonText);
  } catch (err) {
    console.error('Failed to parse JSON from Gemini:', jsonText);
    throw new Error('Gemini response could not be parsed.');
  }

  const trophies = getRandomTrophyCount();
  const endsAt = Timestamp.fromDate(new Date(now.toDate().getTime() + 24 * 60 * 60 * 1000));
  const documentId = uuidv4();

  // Step 3: Write initial activity doc (imageUrl null until image is ready)
  await activitiesRef.doc(documentId).set({
    id: documentId,
    createdAt: now,
    endsAt: endsAt,
    activity: data.activity,
    message: data.message,
    imagePrompt: data.imagePrompt,
    reward: trophies,
    imageUrl: null,
  });

  // Step 4: Generate image with OpenAI
  const genderPairing = getRandomGenderPairing();
  const gptPrompt = `Landscape: ${data.imagePrompt} Randomly choose whether the image includes at least one ${genderPairing}`;

  const imageResp = await openai.images.generate({
    model: 'gpt-image-1',
    prompt: gptPrompt,
    n: 1,
    size: '1536x1024',
    quality: 'medium',
  });

  const imageBase64 = imageResp.data[0].b64_json;
  const imageBuffer = Buffer.from(imageBase64, 'base64');

  // Step 5: Compress and generate blurhash
  const jimpImage = await Jimp.read(imageBuffer);
  jimpImage.quality(90);
  const compressedBuffer = await jimpImage.getBufferAsync(Jimp.MIME_JPEG);
  const width = jimpImage.bitmap.width;
  const height = jimpImage.bitmap.height;
  const pixels = new Uint8ClampedArray(jimpImage.bitmap.data);
  const blurhash = encode(pixels, width, height, 4, 3);

  // Step 6: Upload to Firebase Storage
  const fileName = `activities/${crypto.randomUUID()}.jpg`;
  const file = bucket.file(fileName);
  await file.save(compressedBuffer, { contentType: 'image/jpeg' });
  await file.makePublic();
  const publicImageUrl = `https://storage.googleapis.com/${bucketName}/${fileName}`;

  // Step 7: Update activity doc with image
  await activitiesRef.doc(documentId).update({ imageUrl: publicImageUrl, blurHash: blurhash });

  // Step 8: Create post in posts collection
  await db.collection('posts').doc(documentId).set({
    id: documentId,
    postType: 'activity',
    createdAt: now,
    createdBy: null,
    adminHide: false,
    groupTags: [],
    activityRef: activitiesRef.doc(documentId),
    textContent: data.message,
    imageUrls: [publicImageUrl],
    blurHashes: [blurhash],
    numImages: 1,
    width: 1536,
    height: 1024,
    layout: 'landscape',
  });

  console.log(`✅ Generated daily activity: ${data.activity} (${documentId})`);
});

function getRandomTrophyCount() {
  const weighted = [3, 3, 3, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 6];
  return weighted[Math.floor(Math.random() * weighted.length)];
}

function getRandomGenderPairing() {
  const weighted = [
    'Male', 'Male', 'Male', 'Male', 'Male',
    'Female', 'Female', 'Female', 'Female', 'Female',
    'Male and Female', 'Male and Female',
  ];
  return weighted[Math.floor(Math.random() * weighted.length)];
}
