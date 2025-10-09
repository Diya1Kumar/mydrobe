import Cloth from "../models/Cloth.js";
import Outfit from "../models/Outfit.js";
import { calculateOutfitScore } from "../utils/calculateCompatibility.js";

export const generateOutfit = async (req, res) => {
  try {
    const userId = req.user.id;
    const clothes = await Cloth.find({ userId });

    if (clothes.length < 2)
      return res.status(400).json({ message: "Not enough clothes uploaded" });

    // For demo: randomly pick 3 items
    const selected = clothes.sort(() => 0.5 - Math.random()).slice(0, 3);

    const embeddings = selected.map((c) => c.embedding);
    const score = calculateOutfitScore(embeddings);

    const outfit = new Outfit({
      userId,
      items: selected.map((s) => s._id),
      score,
    });
    await outfit.save();

    res.json({ outfit, score });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
};
