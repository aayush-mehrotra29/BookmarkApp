const functions = require("firebase-functions");
const https = require("https");

exports.fetchCalendar = functions.https.onRequest((req, res) => {
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Methods", "GET, OPTIONS");
  res.set("Access-Control-Allow-Headers", "Content-Type");

  if (req.method === "OPTIONS") {
    res.status(204).send("");
    return;
  }

  const url = req.query.url;
  if (!url) {
    res.status(400).send("Missing url parameter");
    return;
  }

  https.get(url, (response) => {
    let data = "";
    response.on("data", (chunk) => {
      data += chunk;
    });
    response.on("end", () => {
      res.set("Content-Type", "text/calendar; charset=utf-8");
      res.status(response.statusCode).send(data);
    });
  }).on("error", (err) => {
    res.status(500).send("Failed to fetch calendar");
  });
});
