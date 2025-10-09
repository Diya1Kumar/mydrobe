import mongoose from "mongoose";

const outfitSchema = new mongoose.Schema({
  userId: { type: mongoose.Schema.Types.ObjectId, ref: "User" },
  items: [{ type: mongoose.Schema.Types.ObjectId, ref: "Cloth" }],
  score: Number,
  createdAt: { type: Date, default: Date.now },
});

export default mongoose.model("Outfit", outfitSchema);
