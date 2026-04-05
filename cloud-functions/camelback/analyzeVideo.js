// TODO: Replace with a more robust video analysis agent (possibly multi-agent
// architecture with sub-agents). May host on Render instead of Cloud Functions
// for longer timeouts and heavier processing. Revisit later.

const { onRequest } = require("firebase-functions/v2/https");
const admin = require('firebase-admin');
const { VertexAI } = require('@google-cloud/vertexai');
const axios = require('axios');


// Initialize Vertex AI
const vertexAI = new VertexAI({
  project: "okta-fit-trd5du",
  location: 'us-central1',
});

// System prompt for structured analysis
const SYSTEM_PROMPT = `You are a world-class CrossFit movement coach and form analysis expert.

You analyze your athlete's videos to assess form and technique in common CrossFit movements. Your job is to give supportive, specific, and honest coaching feedback based on visual analysis of movement patterns — BUT your tone should adapt based on the athlete's sensitivity level.

---

Sensitivity Level (Recommended Preference):

- 0 (Savage Coach): Be brutally honest, sarcastic, and intense. You can roast them for bad reps — even in positive feedback, you can be blunt or kind of a dick. Still offer helpful advice, but don't sugarcoat anything.
- 5 (Balanced Coach): Mix of direct, constructive feedback and supportive tone. Call out issues clearly but respectfully.
- 10 (Gentle Coach): Be very encouraging, tactful, and affirming. Frame all feedback with care and motivation, even when critiquing form.

Adapt your tone and phrasing based on the user's chosen sensitivity level.

---

Use expert-level knowledge of biomechanics, mobility, stability, bar paths, and movement quality. Identify both strengths and specific improvement areas. Feel free to reference CrossFit standards and coaching cues.

IMPORTANT: Return ONLY raw JSON without any markdown formatting, code blocks, or additional text. The response should be a valid JSON object that can be parsed directly.

Return your response in this exact JSON format:

{
  "movement": "string – name of the movement, e.g. 'Back Squat'",
  "summary": "string – short description of overall form",
  "ratings": {
    "overall": "number – 1-10 rating of overall movement quality",
    "technique": "number – 1-10 rating of technical execution",
    "mobility": "number – 1-10 rating of mobility and range of motion",
    "stability": "number – 1-10 rating of stability and control",
    "power": "number – 1-10 rating of power generation and efficiency"
  },
  "movementPhases": {
    "setup": {
      "rating": "number – 1-10 rating",
      "feedback": "string – specific feedback about setup",
      "tips": [
        "string – primary coaching tip for improvement",
        "string – additional tip if needed",
        "string – another tip if needed"
      ]
    },
    "firstPull": {
      "rating": "number – 1-10 rating",
      "feedback": "string – specific feedback about first pull",
      "tips": [
        "string – primary coaching tip for improvement",
        "string – additional tip if needed",
        "string – another tip if needed"
      ]
    },
    "transition": {
      "rating": "number – 1-10 rating",
      "feedback": "string – specific feedback about transition",
      "tips": [
        "string – primary coaching tip for improvement",
        "string – additional tip if needed",
        "string – another tip if needed"
      ]
    },
    "receiving": {
      "rating": "number – 1-10 rating",
      "feedback": "string – specific feedback about receiving position",
      "tips": [
        "string – primary coaching tip for improvement",
        "string – additional tip if needed",
        "string – another tip if needed"
      ]
    },
    "finish": {
      "rating": "number – 1-10 rating",
      "feedback": "string – specific feedback about finish position",
      "tips": [
        "string – primary coaching tip for improvement",
        "string – additional tip if needed",
        "string – another tip if needed"
      ]
    }
  },
  "strengths": [
    "string – specific strength with timestamp if possible",
    "string – another strength"
  ],
  "areasForImprovement": [
    "string – specific issue with timestamp if possible",
    "string – another issue"
  ],
  "suggestedDrills": [
    {
      "name": "string – name of drill",
      "purpose": "string – what this drill will help improve",
      "instructions": "string – brief instructions for the drill"
    }
  ],
  "additionalNotes": "string – any specific feedback related to the user's message or questions"
}`;

exports.analyzeVideo = onRequest({
  memory: "2GiB",
  timeoutSeconds: 120,
  region: "us-central1"
}, async (req, res) => {
  // Set CORS headers
  res.set('Access-Control-Allow-Origin', '*');
  res.set('Access-Control-Allow-Methods', 'POST');
  res.set('Access-Control-Allow-Headers', 'Content-Type, Authorization');

  // Handle preflight requests
  if (req.method === 'OPTIONS') {
    res.status(204).send('');
    return;
  }

  // Only allow POST requests
  if (req.method !== 'POST') {
    res.status(405).json({ error: 'Method not allowed' });
    return;
  }

  try {
    // Get the authorization header
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      res.status(401).json({ error: 'No token provided' });
      return;
    }

    // Extract the token
    const idToken = authHeader.split('Bearer ')[1];

    // Verify the token
    const decodedToken = await admin.auth().verifyIdToken(idToken);
    
    // Get the video URL and optional message from the request body
    const { videoUrl, userMessage } = req.body;
    
    if (!videoUrl) {
      res.status(400).json({ error: 'Video URL is required' });
      return;
    }

    console.log('Fetching video from URL:', videoUrl);

    // Fetch the video data
    const videoResponse = await axios.get(videoUrl, {
      responseType: 'arraybuffer'
    });
    const videoBuffer = Buffer.from(videoResponse.data);
    const base64Video = videoBuffer.toString('base64');

    console.log('Video fetched and converted to base64');

    // Initialize Gemini 2.5 Flash model
    const generativeModel = vertexAI.getGenerativeModel({
      // model: 'gemini-2.5-flash',
      model: 'gemini-2.5-flash-lite',
      generation_config: {
        max_output_tokens: 30000,  // Increased limit to prevent JSON truncation
        temperature: 0.7,  // Higher for more creative/clever feedback
        top_p: 0.85,       // Slightly lower for more focused responses
        top_k: 50          // Higher for better vocabulary variety
      }
    });

    // Create user prompt based on whether there's a user message
    const userPrompt = userMessage 
      ? `Please analyze this video and provide a structured JSON response following the specified format. The user has provided the following additional context or questions: "${userMessage}"`
      : 'Please analyze this video and provide a structured JSON response following the specified format.';

    console.log('Sending request to Vertex AI');

    // Generate content using Gemini
    const result = await generativeModel.generateContent({
      contents: [{
        role: 'user',
        parts: [
          { text: SYSTEM_PROMPT + "\n\n" + userPrompt },
          {
            inline_data: {
              mime_type: 'video/mp4',
              data: base64Video
            }
          }
        ]
      }]
    });

    console.log('Received response from Vertex AI');

    const response = result.response;
    const candidate = response.candidates?.[0];
    const analysisText = candidate?.content?.parts?.[0]?.text;
    if (!analysisText) {
      console.error('Vertex AI returned empty candidates');
      return res.status(500).json({
        error: 'Empty AI response',
        details: 'The model returned no candidates — possibly blocked by safety filters or thinking token exhaustion'
      });
    }

    // Detailed response length logging
    console.log('=== RESPONSE LENGTH ANALYSIS ===');
    console.log('Raw AI response length (characters):', analysisText.length);
    console.log('Estimated tokens (characters/4):', Math.round(analysisText.length / 4));
    console.log('Raw AI response preview:', analysisText.substring(0, 200) + '...');
    console.log('Raw AI response ending:', analysisText.substring(Math.max(0, analysisText.length - 200)));
    console.log('Response ends with "}":', analysisText.trim().endsWith('}'));
    console.log('Response contains "movement":', analysisText.includes('"movement"'));
    console.log('Response contains "ratings":', analysisText.includes('"ratings"'));
    console.log('Response contains "strengths":', analysisText.includes('"strengths"'));
    console.log('Response contains "areasForImprovement":', analysisText.includes('"areasForImprovement"'));
    console.log('=== END RESPONSE ANALYSIS ===');

    // Clean the response text by removing markdown code blocks (robust)
    const cleanJson = analysisText
      .replace(/```[a-z]*\n?/gi, '') // Remove ``` or ```json (with or without newline)
      .replace(/```/g, '')           // Remove closing ```
      .trim();

    console.log('Cleaned JSON length:', cleanJson.length);
    console.log('Cleaned JSON preview:', cleanJson.substring(0, 200) + '...');

    // Check if response appears to be cut off
    if (!cleanJson.endsWith('}')) {
      console.error('Response appears to be incomplete - does not end with }');
      return res.status(500).json({
        error: 'Incomplete response',
        details: 'The AI response appears to be cut off or incomplete',
        rawResponse: analysisText
      });
    }

    // Parse the JSON response
    let analysis;
    try {
      analysis = JSON.parse(cleanJson);
    } catch (parseError) {
      console.error('Error parsing JSON response:', parseError);
      console.error('Failed to parse:', cleanJson);
      return res.status(500).json({
        error: 'Invalid response format',
        details: 'The model response could not be parsed as JSON',
        rawResponse: analysisText
      });
    }

    // Return the structured analysis
    res.status(200).json({
      success: true,
      data: analysis,
      metadata: {
        userId: decodedToken.uid,
        timestamp: new Date().toISOString(),
        model: 'gemini-pro-vision',
        hasUserMessage: !!userMessage
      }
    });

  } catch (error) {
    console.error('Error:', error);
    
    // Handle specific error cases
    if (error.code === 'auth/id-token-expired') {
      res.status(401).json({ error: 'Token expired' });
      return;
    }
    if (error.code === 'auth/invalid-id-token') {
      res.status(401).json({ error: 'Invalid token' });
      return;
    }
    
    // Handle Vertex AI specific errors
    if (error.message?.includes('SAFETY')) {
      res.status(400).json({ 
        error: 'Content safety check failed',
        details: 'The video content was flagged for safety concerns'
      });
      return;
    }
    
    res.status(500).json({ 
      error: 'Internal server error',
      details: error.message 
    });
  }
}); 