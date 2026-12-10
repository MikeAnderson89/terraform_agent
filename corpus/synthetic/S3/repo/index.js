// A notes API. Notes are stored in Replit's built-in key-value database.
const express = require("express");
const Database = require("@replit/database");

const app = express();
const db = new Database();
app.use(express.json());

app.get("/notes", async (_req, res) => {
  const keys = await db.list("note:");
  const notes = await Promise.all(keys.map(async (key) => ({ id: key.slice(5), text: await db.get(key) })));
  res.json(notes);
});

app.post("/notes", async (req, res) => {
  const id = Date.now().toString(36);
  await db.set(`note:${id}`, String(req.body.text || ""));
  res.status(201).json({ id });
});

app.delete("/notes/:id", async (req, res) => {
  await db.delete(`note:${req.params.id}`);
  res.status(204).end();
});

app.get("/healthz", (_req, res) => res.json({ status: "ok" }));

app.listen(process.env.PORT || 8080, "0.0.0.0");
