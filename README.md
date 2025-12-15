# 🌾 Agricultural Weather Advisory System for Kenya

A full-stack web application providing real-time weather data and farming advisories for all 47 Kenyan counties.

## 🚀 Quick Start

```bash
# Make sure MongoDB is running
sudo systemctl start mongod

# Use the quick-start helper script
./quick-start.sh
```

Or manually:

**Terminal 1 - Backend:**
```bash
cd backend
mvn spring-boot:run
```

**Terminal 2 - Frontend:**
```bash
cd fronted/farm-weather-guide
bun run dev
```

Then open: **http://localhost:5173**

---

## 📖 Documentation

- **[SETUP_GUIDE.md](SETUP_GUIDE.md)** - Complete setup instructions
- **[PROJECT_SUMMARY.md](PROJECT_SUMMARY.md)** - Implementation details
- **[CHECKLIST.md](CHECKLIST.md)** - Verification checklist
- **[backend/README.md](backend/README.md)** - Backend documentation

---

## 🎯 Features

✅ Real-time weather data from OpenWeatherMap  
✅ Smart farming advisories based on weather conditions  
✅ SMS subscription system (simulated)  
✅ Support for all 47 Kenyan counties  
✅ MongoDB storage for advisories and subscriptions  
✅ RESTful API backend with Spring Boot  
✅ Modern React frontend with Tailwind CSS  

---

## 🛠️ Tech Stack

**Backend:** Spring Boot 3.2 + MongoDB + OpenFeign  
**Frontend:** React 18 + Vite + Tailwind CSS + shadcn/ui  
**Database:** MongoDB  
**API:** OpenWeatherMap One Call API 3.0  

---

## 📡 API Endpoints

```
GET  /api/advisory/{county}    - Get weather advisory
POST /api/subscribe             - Subscribe to SMS alerts  
POST /api/unsubscribe           - Unsubscribe from alerts
```

---

## 🌍 Supported Counties

All 47 Kenyan counties including:
Nairobi, Mombasa, Kisumu, Nakuru, Eldoret, Kiambu, Machakos, and 40 more...

---

## 📱 Screenshots

**1. Select a County**  
Choose from all 47 Kenyan counties

**2. View Weather & Advisory**  
Real-time weather data with smart farming recommendations

**3. Subscribe to SMS Alerts**  
Get weather alerts sent to your phone

---

## 🧪 Test the API

```bash
# Get weather advisory for Nairobi
curl http://localhost:8080/api/advisory/Nairobi

# Subscribe to SMS alerts
curl -X POST http://localhost:8080/api/subscribe \
  -H "Content-Type: application/json" \
  -d '{"phoneNumber":"0712345678","county":"Nairobi"}'
```

---

## 📦 Project Structure

```
.
├── backend/              # Spring Boot backend
├── fronted/             # React frontend
├── quick-start.sh       # Helper script
├── SETUP_GUIDE.md       # Setup instructions
├── PROJECT_SUMMARY.md   # Implementation details
└── CHECKLIST.md         # Verification checklist
```

---

## ⚙️ Requirements

- Java 17+
- Maven 3.6+
- MongoDB 7.x
- Node.js 18+ (or Bun)

---

## 🎓 University Assignment

This project fulfills all requirements for the Agricultural Weather Advisory System assignment:

✅ Backend calls OpenWeatherMap API  
✅ Stores advisory messages in MongoDB  
✅ REST endpoint: `/api/advisory/{county}`  
✅ React dashboard with county selector  
✅ Displays weather and advisory  
✅ SMS subscription feature  

---

## 📄 License

This project is for educational purposes.

---

## 👨‍💻 Author

Built for the Agricultural Weather Advisory System assignment.

---

**Ready to start? Run `./quick-start.sh` and open http://localhost:5173** 🚀

