const { onRequest } = require("firebase-functions/v2/https");
const { createRemoteJWKSet, jwtVerify } = require("jose");
const { VertexAI } = require("@google-cloud/vertexai");

const AUTH0_DOMAIN = process.env.AUTH0_DOMAIN || "mattmckelvey.us.auth0.com";
const AUTH0_AUDIENCE = process.env.AUTH0_AUDIENCE || "https://oktafit-api/";
const JWKS = createRemoteJWKSet(
  new URL(`https://${AUTH0_DOMAIN}/.well-known/jwks.json`)
);

const vertexAI = new VertexAI({
  project: "okta-fit-trd5du",
  location: "us-central1",
});

const ANNOUNCEMENT_PROMPT = `You are a helpful assistant that rewrites short admin announcements to make them more polished, professional, and engaging for users. Use clear formatting, capitalize appropriately, and add relevant emojis if suitable (e.g., 📢 for alerts, 🗓 for dates). Keep the message brief and readable. Preserve the original intent and timing. Do not make up new content.

Format your response using light markdown where it improves readability (bold for emphasis, bullet lists if listing items). Keep formatting minimal and appropriate for a mobile app feed. Do not use headings, horizontal rules, or code blocks.`;

const POST_PROMPT = `You are a formatting assistant. Take the user's post text and apply light markdown formatting to improve readability. You may bold key words for emphasis, italicize where appropriate, and use bullet lists if the user is listing items. Do not rewrite, embellish, or change the meaning of the text. Keep the user's original voice and wording intact. Do not add emojis unless the user already included them. Do not use headings, horizontal rules, or code blocks.`;

exports.formatAnnouncement = onRequest(
  { memory: "512MiB", timeoutSeconds: 60, region: "us-central1" },
  async (req, res) => {
    res.set("Access-Control-Allow-Origin", "*");
    res.set("Access-Control-Allow-Methods", "POST, OPTIONS");
    res.set("Access-Control-Allow-Headers", "Content-Type, Authorization");

    if (req.method === "OPTIONS") return res.status(204).send("");
    if (req.method !== "POST") return res.status(405).json({ error: "Method not allowed" });

    try {
      const authHeader = req.headers.authorization;
      if (!authHeader || !authHeader.startsWith("Bearer ")) {
        return res.status(401).json({ error: "No token provided" });
      }

      const token = authHeader.split("Bearer ")[1];
      await jwtVerify(token, JWKS, {
        issuer: `https://${AUTH0_DOMAIN}/`,
        audience: AUTH0_AUDIENCE,
      });

      const { message, mode } = req.body;
      if (!message) return res.status(400).json({ error: "message is required" });

      const systemPrompt = mode === "post" ? POST_PROMPT : ANNOUNCEMENT_PROMPT;
      const userMessage = mode === "post"
        ? `Format this post with light markdown: ${message}`
        : `Update and format this message better for my users: ${message}`;

      const model = vertexAI.getGenerativeModel({
        model: "gemini-2.5-flash-lite",
        generationConfig: {
          temperature: 1,
          topP: 0.95,
          maxOutputTokens: 65535,
        },
      });

      const result = await model.generateContent({
        contents: [{
          role: "user",
          parts: [{ text: `${systemPrompt}\n\n${userMessage}` }],
        }],
      });

      const candidate = result.response.candidates?.[0];
      const formattedText = candidate?.content?.parts?.[0]?.text;

      if (!formattedText) {
        console.warn('Gemini returned empty candidates, returning original message');
        return res.status(200).json({ success: true, formatted: message });
      }

      return res.status(200).json({ success: true, formatted: formattedText });
    } catch (error) {
      console.error("Format error:", error);
      if (error.code === "ERR_JWT_EXPIRED") return res.status(401).json({ error: "Token expired" });
      if (error.code === "ERR_JWT_CLAIM_VALIDATION_FAILED" || error.code === "ERR_JWS_SIGNATURE_VERIFICATION_FAILED") {
        return res.status(401).json({ error: "Invalid token" });
      }
      return res.status(500).json({ error: "Internal server error" });
    }
  }
);
