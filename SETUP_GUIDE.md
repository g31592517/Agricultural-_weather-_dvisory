# Agricultural Weather Advisory System - Complete Setup Guide

## 🎯 Project Overview
This is a full-stack Agricultural Weather Advisory System for Kenyan counties that provides:
- Real-time weather data from OpenWeatherMap API
- Smart farming advisories based on weather conditions
- SMS subscription system (simulated)
- Support for all 47 Kenyan counties

## 📁 Project Structure
```
Weather advisoory/
├── backend/                    # Spring Boot backend
│   ├── src/main/java/
│   ├── src/main/resources/
│   ├── pom.xml
│   └── README.md
└── fronted/
    └── farm-weather-guide/     # React frontend
        ├── src/
        ├── package.json
        └── README.md
```

## 🚀 Quick Start

### Prerequisites
- **Java 17+** (for backend)
- **Maven 3.6+** (for backend)
- **Node.js 18+** (for frontend)
- **MongoDB** (running on localhost:27017)
- **Bun** (optional, for faster frontend builds)

---

## Backend Setup (Spring Boot)

### 1. Start MongoDB
```bash
# Option 1: System service
sudo systemctl start mongod
sudo systemctl status mongod

# Option 2: Docker
docker run -d -p 27017:27017 --name mongodb mongo:latest
```

### 2. Navigate to backend directory
```bash
cd "/home/gohon/Desktop/Weather advisoory/backend"
```

### 3. Build the project
```bash
mvn clean install
```

### 4. Run the backend
```bash
mvn spring-boot:run
```

✅ Backend will start on: **http://localhost:8080**

### 5. Verify backend is running
```bash
# Test advisory endpoint
curl http://localhost:8080/api/advisory/Nairobi
```

---

## Frontend Setup (React + Vite)

### 1. Navigate to frontend directory
```bash
cd "/home/gohon/Desktop/Weather advisoory/fronted/farm-weather-guide"
```

### 2. Install dependencies
```bash
# Using bun (faster)
bun install

# Or using npm
npm install
```

### 3. Run the frontend
```bash
# Using bun
bun run dev

# Or using npm
npm run dev
```

✅ Frontend will start on: **http://localhost:5173**

---

## 🧪 Testing the System

### 1. Open browser
Navigate to: **http://localhost:5173**

### 2. Test Weather Advisory
1. Select a county from the dropdown (e.g., "Nairobi")
2. View real-time weather data
3. Read the farming advisory based on current conditions

### 3. Test SMS Subscription
1. Enter a Kenyan phone number (e.g., "0712345678")
2. Select a county
3. Click "Subscribe to Alerts"
4. Check backend console logs for SMS simulation

### 4. Backend Console Logs
You should see:
```
📱 SMS SIMULATION 📱
To: 0712345678
Message: You are now subscribed to weather alerts for Nairobi county.
Status: SMS would be sent via Africa's Talking or similar service
```

---

## 📡 API Endpoints

### Get Weather Advisory
```http
GET http://localhost:8080/api/advisory/{county}

Example Response:
{
  "id": "676e9a8b2c3d4e5f6a7b8c9d",
  "county": "Nairobi",
  "weatherCondition": "Clear",
  "temperature": 24.5,
  "humidity": 65.0,
  "advisoryText": "Optimal temperature for most crops. Good conditions for planting maize, beans, and vegetables...",
  "createdAt": "2025-12-15T10:30:00"
}
```

### Subscribe to SMS Alerts
```http
POST http://localhost:8080/api/subscribe
Content-Type: application/json

{
  "phoneNumber": "0712345678",
  "county": "Nairobi"
}
```

### Unsubscribe from Alerts
```http
POST http://localhost:8080/api/unsubscribe
Content-Type: application/json

{
  "phoneNumber": "0712345678",
  "county": "Nairobi"
}
```

---

## 🏗️ Backend Architecture

### Files Created (14 files total):
```
backend/src/main/java/com/weather/advisory/
├── AgriculturalWeatherBackendApplication.java  # Main app
├── Advisory.java                               # MongoDB document
├── Subscription.java                           # MongoDB document
├── AdvisoryRepository.java                     # Data access
├── SubscriptionRepository.java                 # Data access
├── CountyCoordinates.java                      # 47 counties with lat/lon
├── WeatherApiClient.java                       # OpenFeign client
├── WeatherResponse.java                        # API response DTO
├── WeatherService.java                         # Weather fetching logic
├── AdvisoryService.java                        # Advisory generation (farming rules)
├── SubscriptionService.java                    # SMS subscription logic
├── AdvisoryController.java                     # REST API endpoint
├── SubscriptionController.java                 # REST API endpoint
└── WebConfig.java                              # CORS configuration
```

### Key Features:
✅ **Simple & Minimal** - Only 14 Java files, no complex patterns  
✅ **OpenWeatherMap Integration** - Free tier API (One Call 3.0)  
✅ **47 Kenyan Counties** - All supported with coordinates  
✅ **Smart Farming Advisories** - Based on temperature, humidity, weather  
✅ **SMS Simulation** - Logs to console (ready for Africa's Talking)  
✅ **MongoDB Storage** - Advisories and subscriptions  
✅ **CORS Enabled** - Works with React frontend  
✅ **Caching** - Advisories cached for 30 minutes  

---

## 🌾 Farming Advisory Logic

The system generates advisories based on:

### Temperature Rules:
- **> 30°C**: High heat warning, increase irrigation
- **25-30°C**: Optimal for most crops (maize, beans)
- **20-25°C**: Moderate, good for maintenance
- **15-20°C**: Cool crops (potatoes, carrots)
- **< 15°C**: Cold warning, protect sensitive crops

### Humidity Rules:
- **> 80%**: Fungal disease risk warning
- **< 40%**: Low humidity, increase watering
- **40-80%**: Favorable conditions

### Weather Condition Rules:
- **Rain/Drizzle**: Delay irrigation, prepare drainage
- **Thunderstorm**: Secure equipment, postpone activities
- **Clear**: Ideal for planting/harvesting
- **Clouds**: Good for transplanting
- **Mist/Fog**: Disease risk, delay pesticides

---

## 🗄️ MongoDB Collections

### advisories
```javascript
{
  "_id": ObjectId("..."),
  "county": "Nairobi",
  "weatherCondition": "Clear",
  "temperature": 24.5,
  "humidity": 65.0,
  "advisoryText": "Optimal temperature for most crops...",
  "createdAt": ISODate("2025-12-15T10:30:00Z")
}
```

### subscriptions
```javascript
{
  "_id": ObjectId("..."),
  "phoneNumber": "0712345678",
  "county": "Nairobi",
  "isActive": true,
  "subscribedAt": ISODate("2025-12-15T10:00:00Z")
}
```

---

## 🐛 Troubleshooting

### MongoDB Connection Error
```
Error: MongoSocketOpenException
```
**Solution:**
```bash
# Start MongoDB
sudo systemctl start mongod

# Or using Docker
docker start mongodb
```

### OpenWeatherMap API Error
```
Error: 401 Unauthorized
```
**Solution:** Wait 1-2 hours for API key activation (new free tier keys)

### CORS Error in Frontend
```
Access-Control-Allow-Origin header
```
**Solution:** Check `WebConfig.java` has your frontend URL

### Port Already in Use
```
Port 8080 is already in use
```
**Solution:**
```bash
# Kill process on port 8080
sudo lsof -i :8080
sudo kill -9 <PID>
```

---

## 📱 SMS Integration (Future Enhancement)

Currently simulated. To integrate real SMS:

### Africa's Talking Integration:
1. Add dependency:
```xml
<dependency>
    <groupId>com.africastalking</groupId>
    <artifactId>core</artifactId>
    <version>3.4.0</version>
</dependency>
```

2. Update `SubscriptionService.java`:
```java
private void simulateSendSMS(String phoneNumber, String message) {
    // Replace with:
    AfricasTalking.initialize(username, apiKey);
    SmsService sms = AfricasTalking.getService(SmsService.INSTANCE);
    sms.send(message, phoneNumber, true);
}
```

---

## 🎓 University Assignment Notes

This implementation fulfills all requirements:

✅ **Backend:**
- Calls OpenWeatherMap API for Kenyan counties
- Stores advisory messages in MongoDB (Advisory entity)
- REST endpoint: `/api/advisory/{county}`

✅ **Frontend:**
- React dashboard with county selector
- Displays weather and advisory
- SMS subscription feature

✅ **Code Quality:**
- Simple, minimal, readable
- No unnecessary abstractions
- Easy to debug in IntelliJ
- University-level Spring Boot assignment

---

## 📊 Testing Commands

```bash
# Test Advisory API
curl http://localhost:8080/api/advisory/Nairobi | jq

# Test Subscribe
curl -X POST http://localhost:8080/api/subscribe \
  -H "Content-Type: application/json" \
  -d '{"phoneNumber":"0712345678","county":"Nairobi"}' | jq

# Test Unsubscribe
curl -X POST http://localhost:8080/api/unsubscribe \
  -H "Content-Type: application/json" \
  -d '{"phoneNumber":"0712345678","county":"Nairobi"}' | jq

# Check MongoDB data
mongosh
> use weather_advisory
> db.advisories.find().pretty()
> db.subscriptions.find().pretty()
```

---

## 🎉 Success Indicators

✅ Backend running on port 8080  
✅ Frontend running on port 5173  
✅ MongoDB connected  
✅ Weather data fetching from OpenWeatherMap  
✅ Farming advisories generating correctly  
✅ SMS simulation logging to console  
✅ All 47 counties working  

---

## 📝 Next Steps

1. **Run Backend**: `cd backend && mvn spring-boot:run`
2. **Run Frontend**: `cd fronted/farm-weather-guide && bun run dev`
3. **Open Browser**: http://localhost:5173
4. **Select County**: Choose "Nairobi" from dropdown
5. **View Advisory**: See real weather data and farming advice
6. **Subscribe to SMS**: Enter phone number and test

**You're all set! 🚀**

