import express from "express";
import cors from "cors";
import dotenv from "dotenv";
import { connectDB } from "./config/db.js";
import clothRoutes from "./routes/clothRoutes.js";
// add near other imports
import authRoutes from "./routes/authRoutes.js";
import userRoutes from "./routes/userRoutes.js";

// after app.use(express.json()) and cors()


dotenv.config();
connectDB();

const app = express();

// ✅ CORS FIRST
app.use(cors({
  origin: "*",
  methods: ["GET", "POST", "PUT", "DELETE"],
  allowedHeaders: ["Content-Type", "Authorization"],
}));

// ✅ JSON PARSER SECOND
app.use(express.json());
app.use("/api/auth", authRoutes);
app.use("/api/users", userRoutes);
// ✅ DEBUG LOGGER (optional)
app.use((req, res, next) => {
  console.log(`➡️ ${req.method} ${req.originalUrl}`);
  next();
});


// ✅ ROOT TEST ROUTE
app.get("/", (req, res) => {
  res.send("MyDrobe backend running ✅");
});
app.post("/test", (req, res) => {
  res.send("POST route working ✅");
});

// ✅ YOUR ROUTES LAST
// ✅ Serve uploaded images publicly
app.use("/uploads", express.static("uploads"));

// ✅ Then use your routes
app.use("/api/clothes", clothRoutes);


const PORT = process.env.PORT || 5050;
app.listen(PORT, '0.0.0.0', () => console.log(`✅ Server running on port ${PORT}`));
