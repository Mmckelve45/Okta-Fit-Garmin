const { getModel } = require("../../utils/vertex-ai");
const axios = require("axios");

const expert = require("./sub-agents/expert");

const SENSITIVITY_LABELS = {
  0: "Savage Coach — brutally honest, sarcastic, intense",
  1: "Very Direct — blunt and no-nonsense",
  2: "Direct — straightforward with minimal sugar-coating",
  3: "Firm — clear and assertive",
  4: "Balanced-Direct — mostly constructive with some edge",
  5: "Balanced — mix of direct feedback and supportive tone",
  6: "Balanced-Supportive — constructive with encouragement",
  7: "Supportive — positive framing with clear guidance",
  8: "Encouraging — warm and motivating",
  9: "Very Encouraging — highly affirming and tactful",
  10: "Gentle Coach — very encouraging, tactful, and affirming",
};

/**
 * Analyze a video: single universal expert, return analysis.
 */
async function analyzeVideo(req, res) {
  const { videoUrl, userMessage, sensitivity } = req.body;

  if (!videoUrl) {
    return res.status(400).json({ error: "videoUrl is required" });
  }

  try {
    // Download video and convert to base64
    const videoResponse = await axios.get(videoUrl, { responseType: "arraybuffer" });
    const base64Video = Buffer.from(videoResponse.data).toString("base64");

    const videoPart = { inlineData: { mimeType: "video/mp4", data: base64Video } };

    // Single expert analysis — no classifier needed
    const modelName = process.env.EXPERT_MODEL || "gemini-2.5-flash";
    const expertModel = getModel(modelName, {
      temperature: 0.7,
      topP: 0.85,
      maxOutputTokens: 30000,
    });

    // Build user prompt with separated sensitivity and instructions
    const sensitivityLevel = sensitivity != null ? Math.round(Number(sensitivity)) : 5;
    const sensitivityLabel = SENSITIVITY_LABELS[sensitivityLevel] || SENSITIVITY_LABELS[5];

    let userPrompt = `Sensitivity preference: ${sensitivityLevel}/10 (${sensitivityLabel}). Adjust your coaching TONE to match this level but DO NOT let this affect numerical ratings.

Please analyze this video and provide a structured JSON response following the specified format.`;

    if (userMessage) {
      userPrompt += `\n\nAdditional context from the athlete: "${userMessage}"`;
    }

    const expertResult = await expertModel.generateContent({
      contents: [{
        role: "user",
        parts: [
          { text: expert.SYSTEM_PROMPT + "\n\n" + userPrompt },
          videoPart,
        ],
      }],
    });

    const analysisText = expertResult.response.candidates[0].content.parts[0].text;
    const cleanJson = analysisText.replace(/```[a-z]*\n?/gi, "").replace(/```/g, "").trim();

    if (!cleanJson.endsWith("}")) {
      return res.status(500).json({
        error: "Incomplete response",
        details: "The AI response appears to be cut off or incomplete",
      });
    }

    let analysis;
    try {
      analysis = JSON.parse(cleanJson);
    } catch {
      return res.status(500).json({
        error: "Invalid response format",
        details: "The model response could not be parsed as JSON",
      });
    }

    return res.status(200).json({
      success: true,
      data: analysis,
      metadata: {
        userId: req.user.firebaseUid,
        timestamp: new Date().toISOString(),
        classifiedMovement: analysis.movement || "Unknown",
        hasUserMessage: !!userMessage,
        model: modelName,
      },
    });
  } catch (error) {
    console.error("Video analysis error:", error);

    if (error.message?.includes("SAFETY")) {
      return res.status(400).json({
        error: "Content safety check failed",
        details: "The video content was flagged for safety concerns",
      });
    }

    return res.status(500).json({ error: "Failed to analyze video", details: error.message });
  }
}

module.exports = { analyzeVideo };
