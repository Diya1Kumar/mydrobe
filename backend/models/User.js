// backend/models/User.js
import mongoose from "mongoose";

const styleProfileSchema = new mongoose.Schema(
  {
    goal: { type: String, trim: true },
    satisfied: { type: String, trim: true },
    ageRange: { type: String, trim: true },
    skinTone: { type: String, trim: true },
    gender: { type: String, trim: true },
    bodyShape: { type: String, trim: true },
  },
  { _id: false }
);

const userSchema = new mongoose.Schema(
  {
    name: { type: String, trim: true },
    phone: { type: String, trim: true },
    email: { type: String, required: true, unique: true, lowercase: true, trim: true },
    password: { type: String }, // hashed; optional for Google-only users
    provider: { type: String, enum: ["local", "google"], default: "local" },
    googleId: { type: String },
    styleProfile: styleProfileSchema,
    styleProfileUpdatedAt: { type: Date },
  },
  { timestamps: true }
);

export default mongoose.model("User", userSchema);
