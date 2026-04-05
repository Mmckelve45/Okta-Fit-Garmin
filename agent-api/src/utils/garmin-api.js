const axios = require("axios");

const GARMIN_BASE_URL = "https://apis.garmin.com";
const PERMISSIONS_URL = `${GARMIN_BASE_URL}/wellness-api/rest/user/permissions`;
const DEREGISTRATION_URL = `${GARMIN_BASE_URL}/wellness-api/rest/user/registration`;
// Training API endpoint for workout import
const WORKOUT_URL = `${GARMIN_BASE_URL}/training-api/workout`;

/**
 * Get the permissions granted by the Garmin user.
 * Returns an array like ["WORKOUT_IMPORT", "HEALTH_EXPORT", ...].
 */
async function getUserPermissions(garminToken) {
  const { data } = await axios.get(PERMISSIONS_URL, {
    headers: { Authorization: `Bearer ${garminToken}` },
  });
  // Garmin returns a JSON array (sometimes wrapped in an object)
  return Array.isArray(data) ? data : data.permissions || [];
}

/**
 * Delete the user's registration with our Garmin app.
 * Returns true on success (HTTP 204).
 */
async function deleteUserRegistration(garminToken) {
  await axios.delete(DEREGISTRATION_URL, {
    headers: { Authorization: `Bearer ${garminToken}` },
  });
  return true;
}

/**
 * Push a workout to Garmin Connect via the Training API.
 *
 * @param {string} garminToken - Valid Garmin access token
 * @param {object} garminWorkout - Garmin-formatted workout object
 * @returns {object} Response from Garmin Training API
 */
async function pushWorkout(garminToken, garminWorkout) {
  const { data } = await axios.post(WORKOUT_URL, garminWorkout, {
    headers: {
      Authorization: `Bearer ${garminToken}`,
      "Content-Type": "application/json",
    },
  });
  return data;
}

// ── Workout format mapping ──

/**
 * Map an OktaFit workout to Garmin Training API format.
 *
 * OktaFit format:
 * {
 *   workout_type: "AMRAP" | "RFT",
 *   duration_minutes: number,
 *   rounds: number,
 *   title: string,
 *   description: string,
 *   exercises: [{ name, description, reps, rep_type, equipment, scaling_options }],
 *   stimulus: string,
 *   coach_notes: string,
 * }
 *
 * Garmin Training API format:
 * {
 *   workoutName: string,
 *   description: string,
 *   sport: { sportKey: string },
 *   workoutSegments: [{ segmentOrder, sportType, workoutSteps: [...] }]
 * }
 */
function mapWorkoutToGarmin(oktaFitWorkout) {
  // Handle both snake_case and camelCase keys from Flutter
  const workout_type = oktaFitWorkout.workout_type || oktaFitWorkout.workoutType;
  const duration_minutes = oktaFitWorkout.duration_minutes || oktaFitWorkout.durationMinutes;
  const rounds = oktaFitWorkout.rounds;
  const title = oktaFitWorkout.title;
  const description = oktaFitWorkout.description;
  const exercises = oktaFitWorkout.exercises || [];
  const stimulus = oktaFitWorkout.stimulus;
  const coach_notes = oktaFitWorkout.coach_notes || oktaFitWorkout.coachNotes;

  console.log(`[Garmin] Parsed: type=${workout_type}, exercises=${exercises.length}, duration=${duration_minutes}, rounds=${rounds}`);

  const descriptionParts = [];
  if (workout_type === "AMRAP" && duration_minutes) {
    descriptionParts.push(`${duration_minutes}-minute AMRAP`);
  } else if (workout_type === "RFT" && rounds) {
    descriptionParts.push(`${rounds} Rounds for Time`);
  }
  if (description) descriptionParts.push(description);
  if (stimulus) descriptionParts.push(`Stimulus: ${stimulus}`);
  if (coach_notes) descriptionParts.push(`Coach Notes: ${coach_notes}`);

  // Build flat steps array (official Garmin Training API format)
  const steps = exercises.map((exercise, index) =>
    mapExerciseToStep(exercise, index + 1)
  );

  const garminWorkout = {
    workoutName: (title || "OktaFit Workout").slice(0, 50),
    description: descriptionParts.join("\n\n").slice(0, 1000),
    sport: "STRENGTH_TRAINING",
    steps,
  };

  // Set estimated duration for AMRAP workouts
  if (workout_type === "AMRAP" && duration_minutes) {
    garminWorkout.estimatedDurationInSecs = duration_minutes * 60;
  }

  return garminWorkout;
}

/**
 * Map a single OktaFit exercise to a Garmin workout step.
 * Uses the official Garmin Training API step format.
 */
function mapExerciseToStep(exercise, order) {
  const name = exercise.name;
  const description = exercise.description;
  const reps = exercise.reps;
  const rep_type = exercise.rep_type || exercise.repType;
  const equipment = exercise.equipment;

  const step = {
    stepOrder: order,
    type: "WorkoutStep",
    intensity: "ACTIVE",
    description: formatStepDescription(name, description, equipment),
    equipmentType: "NONE",
  };

  // Set duration based on rep type
  switch (rep_type) {
    case "reps":
      step.durationType = "REPS";
      step.durationValue = reps || 1;
      break;
    case "duration_seconds":
      step.durationType = "TIME";
      step.durationValue = (reps || 30) * 1000; // milliseconds
      break;
    case "distance_meters":
      step.durationType = "DISTANCE";
      step.durationValue = (reps || 100) * 100; // centimeters
      break;
    default:
      step.durationType = "REPS";
      step.durationValue = reps || 1;
  }

  // Open target (no specific HR/pace target)
  step.targetType = "OPEN";

  // Map exercise category and name
  const category = mapExerciseCategory(name);
  if (category) {
    step.exerciseCategory = category;
    step.exerciseName = name;
  }

  return step;
}

/**
 * Format a human-readable step description.
 */
function formatStepDescription(name, description, equipment) {
  const parts = [name];
  if (description && description !== name) parts.push(description);
  if (equipment) parts.push(`Equipment: ${equipment}`);
  return parts.join(" — ").slice(0, 200);
}

/**
 * Map an OktaFit exercise name to a Garmin exercise category.
 * Returns null if no match found (step will use description only).
 */
function mapExerciseCategory(name) {
  if (!name) return null;
  const lower = name.toLowerCase();

  const categoryMap = {
    // Upper body
    "pull-up": "PULL_UP",
    "pull up": "PULL_UP",
    "chin-up": "PULL_UP",
    "push-up": "PUSH_UP",
    "push up": "PUSH_UP",
    "burpee": "TOTAL_BODY",
    "muscle-up": "PULL_UP",
    "muscle up": "PULL_UP",
    "handstand push-up": "PUSH_UP",
    "hspu": "PUSH_UP",
    "dip": "PUSH_UP",
    "ring dip": "PUSH_UP",

    // Lower body
    "squat": "SQUAT",
    "air squat": "SQUAT",
    "back squat": "SQUAT",
    "front squat": "SQUAT",
    "overhead squat": "SQUAT",
    "goblet squat": "SQUAT",
    "pistol": "SQUAT",
    "pistol squat": "SQUAT",
    "lunge": "LUNGE",
    "walking lunge": "LUNGE",
    "box jump": "PLYO",
    "box step-up": "PLYO",

    // Olympic lifts
    "clean": "OLYMPIC_LIFT",
    "power clean": "OLYMPIC_LIFT",
    "squat clean": "OLYMPIC_LIFT",
    "clean and jerk": "OLYMPIC_LIFT",
    "snatch": "OLYMPIC_LIFT",
    "power snatch": "OLYMPIC_LIFT",
    "squat snatch": "OLYMPIC_LIFT",
    "thruster": "OLYMPIC_LIFT",
    "jerk": "OLYMPIC_LIFT",
    "push jerk": "OLYMPIC_LIFT",
    "split jerk": "OLYMPIC_LIFT",

    // Deadlift / hip hinge
    "deadlift": "DEADLIFT",
    "sumo deadlift": "DEADLIFT",
    "romanian deadlift": "DEADLIFT",
    "rdl": "DEADLIFT",
    "kettlebell swing": "DEADLIFT",
    "kb swing": "DEADLIFT",

    // Core
    "sit-up": "CRUNCH",
    "sit up": "CRUNCH",
    "ghd sit-up": "CRUNCH",
    "toes to bar": "CRUNCH",
    "toes-to-bar": "CRUNCH",
    "t2b": "CRUNCH",
    "knees to elbow": "CRUNCH",
    "plank": "PLANK",

    // Pressing
    "shoulder press": "SHOULDER_PRESS",
    "strict press": "SHOULDER_PRESS",
    "push press": "SHOULDER_PRESS",
    "overhead press": "SHOULDER_PRESS",
    "bench press": "BENCH_PRESS",
    "floor press": "BENCH_PRESS",
    "dumbbell press": "SHOULDER_PRESS",

    // Rowing
    "row": "ROW",
    "barbell row": "ROW",
    "dumbbell row": "ROW",
    "pendlay row": "ROW",

    // Cardio / total body
    "wall ball": "TOTAL_BODY",
    "ball slam": "TOTAL_BODY",
    "man maker": "TOTAL_BODY",
    "devil press": "TOTAL_BODY",
    "rope climb": "TOTAL_BODY",

    // Carry
    "farmer carry": "CARRY",
    "farmer walk": "CARRY",
    "suitcase carry": "CARRY",
  };

  // Exact match
  if (categoryMap[lower]) return categoryMap[lower];

  // Partial match
  for (const [key, value] of Object.entries(categoryMap)) {
    if (lower.includes(key)) return value;
  }

  return null;
}

module.exports = {
  getUserPermissions,
  deleteUserRegistration,
  pushWorkout,
  mapWorkoutToGarmin,
  mapExerciseCategory,
};
