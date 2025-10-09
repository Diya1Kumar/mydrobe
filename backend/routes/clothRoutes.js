import express from "express";
import multer from "multer";
import path from "path";
import fs from "fs";
import sharp from "sharp";
import axios from "axios";
import FormData from "form-data";
import dotenv from "dotenv";
import Cloth from "../models/Cloth.js";

dotenv.config();
const router = express.Router();


/* 🧩 MULTER CONFIGURATION                                                     */

const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    const dir = "uploads/";
    if (!fs.existsSync(dir)) fs.mkdirSync(dir);
    cb(null, dir);
  },
  filename: (req, file, cb) => {
    const unique = Date.now() + "-" + Math.round(Math.random() * 1e9);
    cb(null, unique + path.extname(file.originalname));
  },
});
const upload = multer({ storage });


/* 🧠 ENHANCED UPLOAD: Remove BG + Clean + Enhance                            */

router.post("/upload", upload.single("image"), async (req, res) => {
  try {
    const { userId, category } = req.body;
    if (!req.file)
      return res.status(400).json({ success: false, error: "No image uploaded" });

    const inputPath = req.file.path;
    const cleanedPath = path.join("uploads", `cleaned-${req.file.filename}`);
    const enhancedPath = cleanedPath.replace("cleaned-", "enhanced-");

    console.log("🧠 Processing image:", inputPath);

    /* 1️⃣ Remove background using remove.bg */
    const formData = new FormData();
    formData.append("image_file", fs.createReadStream(inputPath));
    formData.append("size", "auto");

    const removeBgResponse = await axios.post("https://api.remove.bg/v1.0/removebg", formData, {
      headers: {
        ...formData.getHeaders(),
        "X-Api-Key": process.env.REMOVE_BG_API_KEY,
      },
      responseType: "arraybuffer",
    });

    fs.writeFileSync(cleanedPath, removeBgResponse.data);
    fs.unlinkSync(inputPath); // remove original

    /* 2️⃣ Clean + enhance image using Sharp */
    await sharp(cleanedPath)
      .resize(512, 512, { fit: "contain", background: { r: 0, g: 0, b: 0, alpha: 0 } }) // transparent bg
      .modulate({
        brightness: 1.1, // slightly brighter
        saturation: 1.2, // vivid colors
      })
      .linear(1.05, -5) // mild contrast boost
      .sharpen(1, 1, 0.5) // crisp edges
      .png({ quality: 100 }) // preserve alpha (transparency)
      .toFile(enhancedPath);

    fs.unlinkSync(cleanedPath);

    /* 3️⃣ Save new image record */
    const imageUrl = `http://${req.hostname}:5050/${enhancedPath.replace(/\\/g, "/")}`;

    const newCloth = new Cloth({
      userId,
      imageUrl,
      category,
      embedding: [],
    });
    await newCloth.save();

    console.log("✅ Background removed & enhanced image saved:", imageUrl);
    res.json({ success: true, cloth: newCloth });
  } catch (err) {
    console.error("❌ Upload failed:", err.response?.data || err.message);
    res.status(500).json({ success: false, error: err.message });
  }
});


/* 🗑️ DELETE /api/clothes/:id — Remove image + DB record                      */

router.delete("/:id", async (req, res) => {
  try {
    console.log("🗑️ Delete request received for ID:", req.params.id);
    const cloth = await Cloth.findById(req.params.id);
    if (!cloth)
      return res.status(404).json({ success: false, message: "Cloth not found" });

    if (cloth.imageUrl) {
      const localPath = cloth.imageUrl.split("uploads/")[1];
      if (localPath) {
        const fullPath = path.join("uploads", localPath);
        if (fs.existsSync(fullPath)) {
          fs.unlinkSync(fullPath);
          console.log("🧹 Image deleted:", fullPath);
        }
      }
    }

    await Cloth.findByIdAndDelete(req.params.id);
    res.json({ success: true, message: "Deleted successfully" });
  } catch (err) {
    console.error("❌ Delete Error:", err);
    res.status(500).json({ success: false, error: err.message });
  }
});


/* 💾 POST /api/clothes — Add record manually (no upload)                     */

router.post("/", async (req, res) => {
  try {
    const { userId, imageUrl, category, embedding } = req.body;
    const newCloth = new Cloth({ userId, imageUrl, category, embedding });
    await newCloth.save();
    res.json({ success: true, cloth: newCloth });
  } catch (err) {
    console.error("❌ Manual Add Error:", err);
    res.status(500).json({ success: false, error: err.message });
  }
});


/* 👕 GET /api/clothes/:userId — Fetch all user clothes                       */

router.get("/:userId", async (req, res) => {
  try {
    const clothes = await Cloth.find({ userId: req.params.userId });
    res.json(clothes);
  } catch (err) {
    console.error("❌ Fetch Error:", err);
    res.status(500).json({ success: false, error: err.message });
  }
});

export default router;
