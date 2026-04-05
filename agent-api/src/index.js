const express = require("express");
const cors = require("cors");
const agentRoutes = require("./routes/agents");
const garminRoutes = require("./routes/garmin");
const garminBridgeRoutes = require("./routes/garmin-bridge");

const app = express();
const PORT = process.env.PORT || 8080;

// CORS — allow Flutter app requests
app.use(cors({
  origin: true,
  methods: ["GET", "POST", "DELETE", "OPTIONS"],
  allowedHeaders: ["Authorization", "Content-Type"],
}));

app.use(express.json({ limit: "50mb" }));

// Health check (no auth)
app.get("/health", (_req, res) => {
  res.status(200).json({ status: "ok", service: "oktafit-agent-api" });
});

// Agent routes
app.use("/api/agents", agentRoutes);

// Garmin integration routes
app.use("/api/garmin", garminRoutes);

// Garmin OAuth bridge (Auth0 custom social connection proxy)
app.use("/garmin-bridge", garminBridgeRoutes);

app.listen(PORT, () => {
  console.log(`OktaFit Agent API listening on port ${PORT}`);
});
