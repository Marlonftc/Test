import express from "express";
import cors from "cors";
import { MongoClient } from "mongodb";

const app = express();

// Middlewares
app.use(cors());
app.use(express.json());

// Environment variables
const PORT = process.env.PORT || 3000;
const MONGO_URI = process.env.MONGO_URI || "mongodb://localhost:27017";
const DB_NAME = process.env.DB_NAME || "taskmaster";
const COLLECTION = process.env.COLLECTION || "users";

let client;

// Get MongoDB collection (singleton connection)
async function getCollection() {
  if (!client) {
    client = new MongoClient(MONGO_URI);
    await client.connect();
  }
  return client.db(DB_NAME).collection(COLLECTION);
}

// Health check endpoint
app.get("/health", (req, res) => {
  res.json({ status: "ok", service: "taskmaster-backend" });
});

// Create user
app.post("/api/users", async (req, res) => {
  try {
    const { firstNames, lastNames } = req.body;

    if (!firstNames || !lastNames) {
      return res.status(400).json({
        message: "firstNames and lastNames are required"
      });
    }

    const collection = await getCollection();
    const result = await collection.insertOne({
      firstNames,
      lastNames,
      createdAt: new Date()
    });

    res.status(201).json({ id: result.insertedId });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Internal server error" });
  }
});

// List users
app.get("/api/users", async (req, res) => {
  try {
    const collection = await getCollection();
    const users = await collection
      .find({})
      .sort({ createdAt: -1 })
      .toArray();

    res.json({ users });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Internal server error" });
  }
});

app.listen(PORT, () => {
  console.log(`Backend running on http://localhost:${PORT}`);
  console.log(`MongoDB URI: ${MONGO_URI}`);
});
