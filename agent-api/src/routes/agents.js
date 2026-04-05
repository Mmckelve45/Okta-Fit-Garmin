const express = require("express");
const { auth0Middleware } = require("../middleware/auth0");
const { generateWorkout, updateWorkout } = require("../agents/workout-generator");
const { analyzeVideo } = require("../agents/video-analyzer");
const { generateHealthReport } = require("../agents/health-report");

const router = express.Router();

// All agent routes require Auth0 authentication
router.use(auth0Middleware);

router.post("/generate-workout", generateWorkout);
router.post("/generate-workout/update", updateWorkout);
router.post("/analyze-video", analyzeVideo);
router.post("/generate-health-report", generateHealthReport);

module.exports = router;
