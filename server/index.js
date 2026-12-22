import express from "express";
import cors from "cors";
import { randomUUID } from "node:crypto";
import { createClient } from "@supabase/supabase-js";
import { S3Client, PutObjectCommand, GetObjectCommand } from "@aws-sdk/client-s3";
import { getSignedUrl } from "@aws-sdk/s3-request-presigner";

const required = ["R2_ACCOUNT_ID", "R2_ACCESS_KEY_ID", "R2_SECRET_ACCESS_KEY", "R2_BUCKET_NAME", "SUPABASE_URL", "SUPABASE_ANON_KEY"];
for (const name of required) {
  if (!process.env[name]) {
    console.error("Missing required environment variable:", name);
    process.exit(1);
  }
}

const app = express();
const port = Number(process.env.PORT || 3000);
const bucket = process.env.R2_BUCKET_NAME;
const endpoint = process.env.R2_ENDPOINT || `https://${process.env.R2_ACCOUNT_ID}.r2.cloudflarestorage.com`;
const allowedOrigin = process.env.FRONTEND_ORIGIN || "https://vidora.onrender.com";
const supabase = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_ANON_KEY, {
  auth: { persistSession: false, autoRefreshToken: false }
});
const s3 = new S3Client({
  region: "auto",
  endpoint,
  credentials: {
    accessKeyId: process.env.R2_ACCESS_KEY_ID,
    secretAccessKey: process.env.R2_SECRET_ACCESS_KEY
  }
});

app.use(cors({ origin: allowedOrigin.split(",").map(x => x.trim()), methods: ["GET", "POST", "OPTIONS"], allowedHeaders: ["Content-Type", "Authorization"] }));
app.use(express.json({ limit: "16kb" }));

async function requireUser(req, res, next) {
  const header = req.headers.authorization || "";
  const token = header.startsWith("Bearer ") ? header.slice(7) : "";
  if (!token) return res.status(401).json({ error: "Sign in to upload." });
  const { data, error } = await supabase.auth.getUser(token);
  if (error || !data.user) return res.status(401).json({ error: "Your session is invalid. Sign in again." });
  req.user = data.user;
  next();
}

app.get("/health", (_req, res) => res.json({ ok: true, service: "vidora-api" }));

app.post("/api/uploads/presign", requireUser, async (req, res) => {
  try {
    const { kind, filename, contentType, size } = req.body || {};
    const videoTypes = ["video/mp4", "video/webm", "video/ogg"];
    const imageTypes = ["image/jpeg", "image/png", "image/webp"];
    const isVideo = kind === "video";
    const allowed = isVideo ? videoTypes : kind === "thumbnail" ? imageTypes : [];
    const maxSize = isVideo ? 50 * 1024 * 1024 : 5 * 1024 * 1024;
    if (!allowed.includes(contentType)) return res.status(400).json({ error: "That file type is not supported." });
    if (!Number.isSafeInteger(size) || size < 1 || size > maxSize) return res.status(400).json({ error: `File is too large. Maximum size is ${Math.round(maxSize / 1024 / 1024)} MB.` });
    const safeName = String(filename || "upload").replace(/[^a-zA-Z0-9._-]/g, "_").slice(-100) || "upload";
    const key = `${req.user.id}/${randomUUID()}-${safeName}`;
    const command = new PutObjectCommand({ Bucket: bucket, Key: key, ContentType: contentType, ContentLength: size });
    const uploadUrl = await getSignedUrl(s3, command, { expiresIn: 300 });
    res.json({ uploadUrl, key });
  } catch (error) {
    console.error("Presign upload failed:", error);
    res.status(500).json({ error: "Could not prepare the upload." });
  }
});

app.get("/api/media", async (req, res) => {
  try {
    const key = String(req.query.key || "");
    if (!/^[0-9a-f-]{36}\/[a-zA-Z0-9._-]{1,140}$/i.test(key)) return res.status(400).send("Invalid media key.");
    const command = new GetObjectCommand({ Bucket: bucket, Key: key });
    const url = await getSignedUrl(s3, command, { expiresIn: 3600 });
    res.set("Cache-Control", "private, max-age=60");
    res.redirect(302, url);
  } catch (error) {
    console.error("Presign media failed:", error);
    res.status(404).send("Media not found.");
  }
});

app.listen(port, () => console.log(`Vidora API listening on ${port}`));
