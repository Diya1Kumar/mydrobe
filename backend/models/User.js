// backend/models/User.js
import mongoose from "mongoose";

const userSchema = new mongoose.Schema(
  {
    name: { type: String, trim: true },
    phone: { type: String, trim: true },
    email: { type: String, required: true, unique: true, lowercase: true, trim: true },
    password: { type: String }, // hashed; optional for Google-only users
    provider: { type: String, enum: ["local", "google"], default: "local" },
    googleId: { type: String },
  },
  { timestamps: true }
);

export default mongoose.model("User", userSchema);
