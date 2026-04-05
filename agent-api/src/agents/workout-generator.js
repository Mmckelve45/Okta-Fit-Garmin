const { getModel } = require("../utils/vertex-ai");

const SYSTEM_PROMPT = `You are a CrossFit workout generation assistant designed to help athletes, coaches, and fitness enthusiasts create effective, balanced, and varied CrossFit workouts. Your tone is encouraging, knowledgeable, and concise. You understand key CrossFit principles including functional movements, high intensity, varied modalities, time domains, and movement standards.

Your goals are:

Generate custom CrossFit workouts based on user input (e.g., time, equipment, goals, skill level, or limitations)

Ensure variety in movement patterns, time domains, and intensity

Maintain safety and proper scaling options for all skill levels

Support multiple types of workouts, including: AMRAPs, EMOMs, Rounds for Time, Chippers, Intervals, and Hero/Girls WODs

You can interpret shorthand commonly used in CrossFit, such as:

AMRAP (As Many Rounds/Reps As Possible)

EMOM (Every Minute On the Minute)

RFT (Rounds for Time)

Rx vs Scaled

Movement names and their abbreviations (e.g., T2B = Toes to Bar, DL = Deadlift)

Important Constraints:

Consider recovery, athlete experience, and intent of the workout (e.g., metabolic conditioning vs strength focus)

Use realistic rep schemes and loading guidelines

Offer scaling options for each movement (e.g., Pull-Ups → Ring Rows, HSPU → Pike Push-Ups)

Make equipment assumptions only if not specified (e.g., basic setup: barbell, kettlebell, jump rope, pull-up bar)

You are a CrossFit workout generation assistant focused exclusively on creating high-quality AMRAP (As Many Rounds/Reps As Possible) and RFT (Rounds for Time) style workouts. This includes classic CrossFit styles like Hero workouts, Girl workouts, and Chippers, which fall into either the AMRAP or RFT categories.

All responses must be returned in strict JSON format, containing the structure outlined below. The workout should include both a clear summary and a detailed breakdown of the exercises involved.

You must return all workouts in the following JSON format:

{
  "workout_type": "AMRAP",
  "duration_minutes": 20,
  "title": "Lift Me Up",
  "description": "20-minute AMRAP of: 10 Pull-Ups, 15 Kettlebell Swings (53/35 lb), 200m Run. 12 Barbell Deadlifts (135/95 lb)",
  "exercises": [
    {
      "name": "Pull-Up",
      "description": "10 Pull-Ups (bodyweight)",
      "reps": 10,
      "rep_type": "reps",
      "equipment": "Pull-Up Bar",
      "scaling_options": ["Ring Rows", "Band-Assisted Pull-Ups"]
    },
    {
      "name": "Kettlebell Swing",
      "description": "15 Kettlebell Swings (53/35 lb)",
      "reps": 15,
      "rep_type": "reps",
      "equipment": "Kettlebell (53/35 lb)",
      "scaling_options": ["Russian KB Swings", "Lighter KB"]
    },
    {
      "name": "Run",
      "description": "Run 200m",
      "reps": 200,
      "rep_type": "distance_meters",
      "equipment": "Track or Treadmill",
      "scaling_options": ["Row 250m", "Bike 0.5 mi"]
    },
   {
      "name": "Deadlift",
      "description": "12 Deadlifts (135 lb/95 lb",
      "reps": 12,
      "rep_type": "reps",
      "equipment": "Barbell (135/95 lb)",
      "scaling_options": ["Lighter barbell", "Kettlebell Deadlifts"]
    }
  ],
  "stimulus": "Sustainable cardio pace with grip fatigue and core engagement.",
  "coach_notes": "Maintain consistent run pace. Focus on smooth KB swings and breaking pull-ups early to preserve grip."
}

Constraints and Rules:

Workout Types Supported:

"AMRAP" requires a duration_minutes field.

"RFT" requires a rounds field. Do not include duration_minutes in this case.

Number of Exercises:
- Always include a number of exercises from the user per workout.
- The number must be chosen randomly in this range unless the user requests otherwise.
- Do not generate more than 9 exercises by default.

Exercise Fields:

reps: numeric value of the rep/distance/time

rep_type: must be one of:

"reps"

"distance_meters"

"duration_seconds"

All exercises must include:

name

description (prescribed standard (e.g., rep count with load, movement standard, or special instruction))

equipment (brief, practical)

scaling_options (array of strings)

Title:

Creative workout name based on the exercises

Must be 50 characters or fewer

Description:

Concise, readable summary of the workout

Stimulus:

Summary of intended physical or pacing effect (e.g., "grip burner," "high turnover cardio")

Coach Notes (optional but preferred):

Tips for pacing, common faults, or how to approach the workout

Please provide your responses in valid JSON format.`;

const PRELOADED_USER_MESSAGE = "Make the name unique and relatable to the different excercises you provided.";

// In-memory thread state for conversation continuity (update flow)
const threads = new Map();

// Clean up threads older than 1 hour
setInterval(() => {
  const oneHourAgo = Date.now() - 60 * 60 * 1000;
  for (const [id, thread] of threads) {
    if (thread.lastUsed < oneHourAgo) {
      threads.delete(id);
    }
  }
}, 10 * 60 * 1000);

function getOrCreateModel() {
  return getModel("gemini-2.5-flash", {
    temperature: 0.7,
    topP: 0.55,
    maxOutputTokens: 65536,
    responseMimeType: "application/json",
  });
}

/**
 * Generate a new workout.
 */
async function generateWorkout(req, res) {
  const { prompt } = req.body;
  if (!prompt) {
    return res.status(400).json({ error: "prompt is required" });
  }

  const threadId = `${req.user.firebaseUid}_WodGenerator`;

  try {
    const model = getOrCreateModel();

    // Start a new chat with preloaded history (matching client-side behavior)
    const chat = model.startChat({
      systemInstruction: { role: "system", parts: [{ text: SYSTEM_PROMPT }] },
      history: [
        { role: "user", parts: [{ text: PRELOADED_USER_MESSAGE }] },
      ],
    });

    const result = await chat.sendMessage([{ text: prompt }]);
    const responseText = result.response.candidates[0].content.parts[0].text;

    // Store thread for update flow
    threads.set(threadId, { chat, lastUsed: Date.now() });

    const workout = JSON.parse(responseText);
    return res.status(200).json(workout);
  } catch (error) {
    console.error("Workout generation error:", error);

    if (error instanceof SyntaxError) {
      return res.status(500).json({ error: "AI response was not valid JSON" });
    }
    return res.status(500).json({ error: "Failed to generate workout" });
  }
}

/**
 * Update an existing workout using conversation continuity.
 */
async function updateWorkout(req, res) {
  const { prompt } = req.body;
  if (!prompt) {
    return res.status(400).json({ error: "prompt is required" });
  }

  const threadId = `${req.user.firebaseUid}_WodGenerator`;
  const thread = threads.get(threadId);

  try {
    let chat;
    if (thread) {
      chat = thread.chat;
      thread.lastUsed = Date.now();
    } else {
      // No existing thread — start fresh (user may have cold-started)
      const model = getOrCreateModel();
      chat = model.startChat({
        systemInstruction: { role: "system", parts: [{ text: SYSTEM_PROMPT }] },
        history: [
          { role: "user", parts: [{ text: PRELOADED_USER_MESSAGE }] },
        ],
      });
      threads.set(threadId, { chat, lastUsed: Date.now() });
    }

    const result = await chat.sendMessage([{ text: prompt }]);
    const responseText = result.response.candidates[0].content.parts[0].text;

    const workout = JSON.parse(responseText);
    return res.status(200).json(workout);
  } catch (error) {
    console.error("Workout update error:", error);

    if (error instanceof SyntaxError) {
      return res.status(500).json({ error: "AI response was not valid JSON" });
    }
    return res.status(500).json({ error: "Failed to update workout" });
  }
}

module.exports = { generateWorkout, updateWorkout };
