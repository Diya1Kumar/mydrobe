import mongoose from "mongoose";

const clothSchema = new mongoose.Schema({
  userId: { type: String, required: true },
  imageUrl: { type: String, required: true },
  category: { type: String, required: true },
  embedding: { type: [Number], required: true }, // 2048 floats
  createdAt: { type: Date, default: Date.now },
});

export default mongoose.model("Cloth", clothSchema);
