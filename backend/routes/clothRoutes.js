import express from "express";
import multer from "multer";
import path from "path";
import fs from "fs";
import Cloth from "../models/Cloth.js";

const router = express.Router();

// ✅ Configure multer for image uploads
const storage = multer.diskStorage({
  destination: function (req, file, cb) {
    const uploadDir = "uploads/";
    if (!fs.existsSync(uploadDir)) {
      fs.mkdirSync(uploadDir);
    }
    cb(null, uploadDir);
  },
  filename: function (req, file, cb) {
    const uniqueSuffix = Date.now() + "-" + Math.round(Math.random() * 1e9);
    cb(null, uniqueSuffix + path.extname(file.originalname));
  },
});

const upload = multer({ storage });


// ✅ DELETE /api/clothes/:id — delete DB entry + remove file
router.delete("/:id", async (req, res) => {
  try {
    console.log("🗑️ Delete request received for ID:", req.params.id);

    const cloth = await Cloth.findById(req.params.id);
    if (!cloth) {
      console.log("⚠️ No cloth found for this ID");
      return res
        .status(404)
        .json({ success: false, message: "Cloth not found" });
    }

    // 🧹 Delete image file from uploads folder if it exists
    if (cloth.imageUrl) {
      const localPath = cloth.imageUrl.split("uploads/")[1];
      if (localPath) {
        const fullPath = path.join("uploads", localPath);
        if (fs.existsSync(fullPath)) {
          fs.unlinkSync(fullPath);
          console.log("🧹 Image file deleted:", fullPath);
        }
      }
    }

    await Cloth.findByIdAndDelete(req.params.id);
    console.log("✅ Cloth deleted successfully:", req.params.id);
    res.json({ success: true, message: "Deleted successfully" });
  } catch (err) {
    console.error("❌ Delete Error:", err);
    res.status(500).json({ success: false, error: err.message });
  }
});


// ✅ POST /api/clothes/upload — upload image & save to DB
router.post("/upload", upload.single("image"), async (req, res) => {
  try {
    const { userId, category } = req.body;
    if (!req.file) {
      return res.status(400).json({ error: "No image uploaded" });
    }

    // Construct accessible URL
    const imageUrl = `http://${req.hostname}:5050/${req.file.path.replace(
      /\\/g,
      "/"
    )}`;

    const newCloth = new Cloth({
      userId,
      imageUrl,
      category,
      embedding: [],
    });

    await newCloth.save();
    console.log("✅ Image uploaded & record saved:", newCloth._id);
    res.json({ success: true, cloth: newCloth });
  } catch (err) {
    console.error("❌ Upload Error:", err);
    res.status(500).json({ success: false, error: err.message });
  }
});


// ✅ POST /api/clothes — save record with pre-existing imageUrl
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


// ✅ GET /api/clothes/:userId — fetch all clothes for a user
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
