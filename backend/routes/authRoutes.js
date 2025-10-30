// backend/routes/authRoutes.js
import express from "express";
import bcrypt from "bcryptjs";
import jwt from "jsonwebtoken";
import dotenv from "dotenv";
import { OAuth2Client } from "google-auth-library";
import User from "../models/User.js";

dotenv.config();

const router = express.Router();
const JWT_SECRET = process.env.JWT_SECRET || "dev_secret_change_me";
const GOOGLE_CLIENT_ID = process.env.GOOGLE_CLIENT_ID || ""; // from GCP console
const googleClient = GOOGLE_CLIENT_ID ? new OAuth2Client(GOOGLE_CLIENT_ID) : null;

function signToken(user) {
  return jwt.sign(
    { uid: user._id, email: user.email, provider: user.provider },
    JWT_SECRET,
    { expiresIn: "7d" }
  );
}

// POST /api/auth/signup
router.post("/signup", async (req, res) => {
  try {
    const { name, phone, email, password } = req.body;
    if (!email || !password) return res.status(400).json({ success: false, message: "Email & password required" });

    const exists = await User.findOne({ email });
    if (exists) return res.status(409).json({ success: false, message: "Email already registered" });

    const hash = await bcrypt.hash(password, 10);
    const user = await User.create({ name, phone, email, password: hash, provider: "local" });

    const token = signToken(user);
    const sanitizedUser = {
      id: user._id,
      email: user.email,
      name: user.name,
      styleProfile: user.styleProfile || null,
      styleProfileUpdatedAt: user.styleProfileUpdatedAt || null,
    };
    res.json({ success: true, token, user: sanitizedUser });
  } catch (e) {
    console.error("Signup error:", e);
    res.status(500).json({ success: false, message: "Signup failed" });
  }
});

// POST /api/auth/login
router.post("/login", async (req, res) => {
  try {
    const { email, password } = req.body;
    const user = await User.findOne({ email, provider: "local" });
    if (!user) return res.status(401).json({ success: false, message: "Invalid credentials" });

    const ok = await bcrypt.compare(password, user.password || "");
    if (!ok) return res.status(401).json({ success: false, message: "Invalid credentials" });

    const token = signToken(user);
    const sanitizedUser = {
      id: user._id,
      email: user.email,
      name: user.name,
      styleProfile: user.styleProfile || null,
      styleProfileUpdatedAt: user.styleProfileUpdatedAt || null,
    };
    res.json({ success: true, token, user: sanitizedUser });
  } catch (e) {
    console.error("Login error:", e);
    res.status(500).json({ success: false, message: "Login failed" });
  }
});

// POST /api/auth/google  (expects { idToken })
router.post("/google", async (req, res) => {
  try {
    const { idToken } = req.body;
    if (!googleClient) return res.status(500).json({ success: false, message: "Google not configured" });
    if (!idToken) return res.status(400).json({ success: false, message: "idToken required" });

    const ticket = await googleClient.verifyIdToken({
      idToken,
      audience: GOOGLE_CLIENT_ID,
    });
    const payload = ticket.getPayload(); // { sub, email, name, picture, ... }

    const googleId = payload.sub;
    const email = (payload.email || "").toLowerCase();

    let user = await User.findOne({ email });
    if (!user) {
      user = await User.create({
        name: payload.name || "",
        email,
        provider: "google",
        googleId,
      });
    }

    const token = signToken(user);
    const sanitizedUser = {
      id: user._id,
      email: user.email,
      name: user.name,
      styleProfile: user.styleProfile || null,
      styleProfileUpdatedAt: user.styleProfileUpdatedAt || null,
    };
    res.json({ success: true, token, user: sanitizedUser });
  } catch (e) {
    console.error("Google auth error:", e);
    res.status(401).json({ success: false, message: "Google verification failed" });
  }
});

export default router;
