// firebase/agent-api/src/fga/checkPermission.js
// Server-side FGA enforcement for the health report agent.
// Imported locally by health report agent: require('../fga/checkPermission')
// Does NOT make network calls to Cloud Functions — calls FGA directly via M2M creds.
const { getFgaClient } = require('./fgaClient');

/**
 * Check FGA permissions for one or more health data types.
 * @param {string} auth0Sub - Raw Auth0 sub (e.g. "auth0|abc123"), NOT firebase UID
 * @param {string[]} dataTypes - Array from ['steps','sleep','heart_rate','workouts']
 * @returns {Promise<Object>} - e.g. { steps: true, sleep: false, heart_rate: true, workouts: false }
 */
async function checkHealthPermissions(auth0Sub, dataTypes) {
  console.log(`[FGA] checkHealthPermissions: auth0Sub=${auth0Sub}, dataTypes=${dataTypes.join(',')}`);
  const fgaClient = getFgaClient();
  const results = {};
  for (const dataType of dataTypes) {
    try {
      const { allowed } = await fgaClient.check(
        {
          user: `user:${auth0Sub}`,
          relation: 'viewer',
          object: `health_data_type:${dataType}`,
        },
        { authorizationModelId: process.env.FGA_MODEL_ID }
      );
      results[dataType] = allowed;
    } catch (err) {
      console.error(`[FGA] check failed for ${dataType}: ${err.message}`);
      results[dataType] = false; // fail-closed
    }
  }
  console.log(`[FGA] Permission results:`, results);
  return results;
}

module.exports = { checkHealthPermissions };
