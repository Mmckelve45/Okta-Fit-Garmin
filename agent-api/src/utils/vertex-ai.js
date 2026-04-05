const { VertexAI } = require("@google-cloud/vertexai");

const PROJECT_ID = process.env.GCP_PROJECT_ID || "okta-fit-trd5du";
const LOCATION = process.env.GCP_LOCATION || "us-central1";

const vertexAI = new VertexAI({ project: PROJECT_ID, location: LOCATION });

/**
 * Returns a Vertex AI GenerativeModel with the given config.
 */
function getModel(modelName, { temperature, topP, maxOutputTokens, responseMimeType } = {}) {
  return vertexAI.getGenerativeModel({
    model: modelName,
    generationConfig: {
      temperature: temperature ?? 0.7,
      topP: topP ?? 0.85,
      maxOutputTokens: maxOutputTokens ?? 65536,
      ...(responseMimeType && { responseMimeType }),
    },
  });
}

module.exports = { vertexAI, getModel };
