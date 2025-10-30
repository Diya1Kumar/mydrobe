import express from "express";
import jwt from "jsonwebtoken";
import dotenv from "dotenv";
import User from "../models/User.js";

dotenv.config();

const router = express.Router();
const JWT_SECRET = process.env.JWT_SECRET || "dev_secret_change_me";

function requireAuth(req, res, next) {
  const header = req.headers.authorization || "";
  const token = header.startsWith("Bearer ") ? header.slice(7) : null;
  if (!token) {
    return res
      .status(401)
      .json({ success: false, message: "Authorization token missing" });
  }
  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    req.user = decoded;
    return next();
  } catch (err) {
    return res
      .status(401)
      .json({ success: false, message: "Invalid or expired token" });
  }
}

router.get("/me/style-profile", requireAuth, async (req, res) => {
  try {
    const user = await User.findById(req.user.uid).select(
      "styleProfile styleProfileUpdatedAt"
    );
    if (!user) {
      return res.status(404).json({ success: false, message: "User not found" });
    }
    return res.json({
      success: true,
      styleProfile: user.styleProfile || null,
      updatedAt: user.styleProfileUpdatedAt || null,
    });
  } catch (err) {
    console.error("Fetch style profile error:", err);
    return res.status(500).json({ success: false, message: "Failed to fetch style profile" });
  }
});

router.put("/me/style-profile", requireAuth, async (req, res) => {
  try {
    const { goal, satisfied, ageRange, skinTone, gender, bodyShape } = req.body;

    const update = {
      styleProfile: {
        goal: goal ?? null,
        satisfied: satisfied ?? null,
        ageRange: ageRange ?? null,
        skinTone: skinTone ?? null,
        gender: gender ?? null,
        bodyShape: bodyShape ?? null,
      },
      styleProfileUpdatedAt: new Date(),
    };

    const user = await User.findByIdAndUpdate(req.user.uid, update, {
      new: true,
      runValidators: true,
    });

    if (!user) {
      return res.status(404).json({ success: false, message: "User not found" });
    }

    return res.json({
      success: true,
      styleProfile: user.styleProfile || null,
      updatedAt: user.styleProfileUpdatedAt || null,
    });
  } catch (err) {
    console.error("Update style profile error:", err);
    return res.status(500).json({ success: false, message: "Failed to update style profile" });
  }
});

export default router;
