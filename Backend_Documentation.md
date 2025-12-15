# Agricultural Weather Advisory System - Backend Documentation

**Project**: Agricultural Weather Advisory System  
**Technology Stack**: Spring Boot 3.2.0, MongoDB, OpenFeign, Java 17+  
**Date**: December 16, 2025

---

## Table of Contents
1. [System Overview](#system-overview)
2. [Architecture](#architecture)
3. [Core Components](#core-components)
4. [API Endpoints](#api-endpoints)
5. [Data Flow](#data-flow)
6. [MongoDB Collections](#mongodb-collections)
7. [External Integrations](#external-integrations)

---

## System Overview

The backend is a RESTful API service built with Spring Boot that provides weather advisory data and SMS subscription management for Kenyan counties. It integrates with OpenWeatherMap API to fetch real-time weather data and generates agricultural advisories based on weather conditions.

### Key Features
- Real-time weather data fetching for 47 Kenyan counties
- Rule-based agricultural advisory generation
- SMS subscription management (simulated)
- MongoDB persistence for advisories and subscriptions
- CORS-enabled for React frontend integration
- Advisory caching (30-minute TTL)

---

## Architecture

### Application Entry Point

**File**: `AgriculturalWeatherBackendApplication.java`

**Purpose**: Main Spring Boot application class that bootstraps the entire backend system and manages frontend server lifecycle.

**Execution Flow**:
1. Application starts via `main()` method
2. Spring Boot auto-configuration initializes:
   - MongoDB connection
   - Feign clients
   - Web server (Tomcat on port 8080)
3. `FrontendLauncher` component starts after application is ready
4. Frontend dev server is launched automatically (npm/bun/yarn/pnpm)

**Key Classes**:

```java
@SpringBootApplication
@EnableFeignClients
public class AgriculturalWeatherBackendApplication
```

- **@SpringBootApplication**: Composite annotation enabling auto-configuration, component scanning, and configuration
- **@EnableFeignClients**: Activates Feign for declarative HTTP client creation

**Frontend Launcher Component**:

```java
@Component
class FrontendLauncher {
    @EventListener(ApplicationReadyEvent.class)
    public void startFrontend()
}
```

**Purpose**: Automatically starts the React frontend server when backend is ready.

**Execution Logic**:
1. Listens for `ApplicationReadyEvent` (fired after backend starts)
2. Locates frontend directory: `../fronted/farm-weather-guide`
3. Detects available package manager (npm, bun, yarn, pnpm)
4. Executes `<package-manager> run dev` in frontend directory
5. Registers shutdown hook to terminate frontend when backend stops

**Why This Exists**: Enables single-command startup for both backend and frontend, simplifying development workflow.

**Connection to Other Files**:
- **Called by**: Spring Boot framework on application startup
- **Calls**: Operating system process builder to start frontend server
- **Data Flow**: One-way - backend → frontend process (no data exchange)

---

## Core Components

### 1. Advisory Management

#### Advisory.java

**Path**: `com.weather.advisory.Advisory`

**Purpose**: MongoDB document model representing a weather advisory for a specific county.

**MongoDB Mapping**:
```java
@Document(collection = "advisories")
```
- **Collection Name**: `advisories`
- **Primary Key**: `@Id String id` (auto-generated ObjectId)

**Fields**:
- `id`: Unique identifier (MongoDB ObjectId)
- `county`: Kenyan county name (e.g., "Nairobi", "Mombasa")
- `weatherCondition`: Main weather condition (e.g., "Rain", "Clear", "Clouds")
- `temperature`: Temperature in Celsius (Double)
- `humidity`: Humidity percentage (Double)
- `advisoryText`: Generated farming advisory text
- `createdAt`: Timestamp when advisory was created

**Data Lifecycle**:
1. **Create**: Advisory created when county weather is fetched
2. **Read**: Retrieved by county name, sorted by creation date (newest first)
3. **Cache**: Advisories valid for 30 minutes before refresh
4. **No Delete**: Advisories accumulate in database (no automatic expiry)

**Why MongoDB**: Document-based storage ideal for:
- Flexible schema for advisory text variations
- Easy querying by county and timestamp
- No complex relationships required

**Connection to Other Files**:
- **Used by**: AdvisoryService (create/read), AdvisoryRepository (persistence)
- **Serialized to**: JSON for REST API responses
- **Stored in**: MongoDB `advisories` collection

---

#### AdvisoryRepository.java

**Path**: `com.weather.advisory.AdvisoryRepository`

**Purpose**: MongoDB data access layer for Advisory entities.

**Execution Flow**:
1. Spring Data MongoDB generates implementation at runtime
2. No manual query writing required for standard CRUD operations

**Key Methods**:

```java
Optional<Advisory> findTopByCountyOrderByCreatedAtDesc(String county)
```

**Query Translation**:
```mongodb
db.advisories.find({ county: "Nairobi" })
  .sort({ createdAt: -1 })
  .limit(1)
```

**Purpose**: Retrieves the most recent advisory for a given county.

**Inputs**: 
- `county` (String): County name

**Outputs**:
- `Optional<Advisory>`: Contains advisory if found, empty otherwise

**Side Effects**:
- Read-only operation
- Uses MongoDB index on `county` and `createdAt` (if created)

**Why This Query**:
- Supports advisory caching strategy
- Avoids fetching unnecessary old advisories
- Efficient retrieval with sorting

**Connection to Other Files**:
- **Called by**: AdvisoryService.getOrCreateAdvisory()
- **Extends**: MongoRepository (provides save, findAll, deleteById, etc.)
- **Database**: Queries MongoDB `advisories` collection

---

#### AdvisoryService.java

**Path**: `com.weather.advisory.AdvisoryService`

**Purpose**: Business logic for advisory generation and management. Implements caching strategy and generates rule-based farming advisories.

**Execution Flow**:

**Method**: `getOrCreateAdvisory(String county)`

1. Check MongoDB for recent advisory (< 30 minutes old)
   ```java
   Optional<Advisory> existing = advisoryRepository.findTopByCountyOrderByCreatedAtDesc(county);
   if (existing.isPresent() && existing.get().getCreatedAt().isAfter(LocalDateTime.now().minusMinutes(30))) {
       return existing.get(); // Return cached advisory
   }
   ```

2. If no recent advisory found, fetch fresh weather data:
   ```java
   WeatherResponse weather = weatherService.fetchWeather(county);
   ```

3. Extract weather parameters:
   - Temperature (Celsius)
   - Humidity (percentage)
   - Condition (Rain, Clear, Clouds, etc.)
   - Description (detailed condition)

4. Generate farming advisory text:
   ```java
   String advisoryText = generateFarmingAdvisory(temperature, humidity, condition, description);
   ```

5. Create new Advisory entity:
   ```java
   Advisory advisory = new Advisory();
   advisory.setCounty(county);
   advisory.setTemperature(temperature);
   advisory.setHumidity(humidity);
   advisory.setWeatherCondition(condition);
   advisory.setAdvisoryText(advisoryText);
   advisory.setCreatedAt(LocalDateTime.now());
   ```

6. Save to MongoDB and return:
   ```java
   return advisoryRepository.save(advisory);
   ```

**Inputs**:
- `county` (String): Kenyan county name

**Outputs**:
- `Advisory`: Complete advisory object with weather data and farming advice

**Side Effects**:
- May trigger external API call to OpenWeatherMap
- Writes new advisory to MongoDB
- Logs advisory creation

**Advisory Generation Logic**:

**Method**: `generateFarmingAdvisory(temp, humidity, condition, description)`

**Temperature-Based Rules**:
- **> 30°C**: High temperature warning, irrigation advice
- **25-30°C**: Optimal for most crops
- **20-25°C**: Moderate, suitable for planting
- **15-20°C**: Cool crops (potatoes, carrots, leafy greens)
- **< 15°C**: Cold warning, delay planting

**Humidity-Based Rules**:
- **> 80%**: Fungal disease risk warning
- **< 40%**: Low humidity, increase watering
- **40-80%**: Favorable conditions

**Weather Condition Rules**:
- **Rain/Drizzle**: Delay irrigation, prepare drainage
- **Thunderstorm**: Secure equipment, postpone outdoor work
- **Clear**: Ideal for planting, pesticide application
- **Clouds**: Reduced heat stress, good for transplanting
- **Mist/Fog**: Disease risk, delay pesticide application

**Output**: Concatenated advisory text with all applicable recommendations.

**Connection to Other Files**:
- **Called by**: AdvisoryController.getAdvisory()
- **Calls**: WeatherService.fetchWeather(), AdvisoryRepository.save()
- **Uses**: Advisory (entity), WeatherResponse (DTO)

---

#### AdvisoryController.java

**Path**: `com.weather.advisory.AdvisoryController`

**Purpose**: REST API endpoint for frontend to fetch weather advisories.

**Annotations**:
- **@RestController**: Marks class as REST controller (auto-serializes responses to JSON)
- **@RequestMapping("/api/advisory")**: Base path for all endpoints in this controller
- **@CrossOrigin**: Allows requests from frontend ports (5173, 3000, 8081)

**Endpoint**:

```java
@GetMapping("/{county}")
public ResponseEntity<Advisory> getAdvisory(@PathVariable String county)
```

**HTTP Method**: GET  
**URL Pattern**: `/api/advisory/{county}`  
**Example**: `GET http://localhost:8080/api/advisory/Nairobi`

**Execution Flow**:

1. **Request Received**: Frontend sends GET request with county name in URL
   ```
   GET /api/advisory/Nairobi
   ```

2. **Path Variable Extraction**: Spring extracts "Nairobi" from URL
   ```java
   @PathVariable String county
   ```

3. **Logging**: Request logged for debugging
   ```java
   log.info("Received request for advisory: {}", county);
   ```

4. **Service Call**: Delegates to AdvisoryService
   ```java
   Advisory advisory = advisoryService.getOrCreateAdvisory(county);
   ```

5. **Success Response**: Returns HTTP 200 with advisory JSON
   ```java
   return ResponseEntity.ok(advisory);
   ```

6. **Error Handling**:
   - **IllegalArgumentException** (invalid county) → HTTP 400 Bad Request
   - **Exception** (other errors) → HTTP 500 Internal Server Error

**Inputs**:
- `county` (String): County name from URL path

**Outputs**:
- **Success**: HTTP 200, Advisory JSON
  ```json
  {
    "id": "67890abc123def456",
    "county": "Nairobi",
    "weatherCondition": "Clouds",
    "temperature": 17.66,
    "humidity": 82.0,
    "advisoryText": "Cool temperatures. Good for crops like potatoes...",
    "createdAt": "2025-12-16T10:30:00"
  }
  ```
- **Error**: HTTP 400/500, empty body

**Side Effects**:
- May trigger weather API call
- May write advisory to database
- Logs request and errors

**CORS Configuration**:
```java
@CrossOrigin(origins = {"http://localhost:5173", "http://localhost:3000", "http://localhost:8081"})
```
- Allows React frontend on different ports to call this endpoint
- Without this, browser would block cross-origin requests

**Connection to Other Files**:
- **Called by**: Frontend WeatherAdvisory.jsx component
- **Calls**: AdvisoryService.getOrCreateAdvisory()
- **Returns**: Advisory entity (auto-serialized to JSON)

---

### 2. Weather Data Fetching

#### WeatherService.java

**Path**: `com.weather.advisory.WeatherService`

**Purpose**: Coordinates weather data fetching from OpenWeatherMap API using county-to-coordinates mapping.

**Execution Flow**:

**Method**: `fetchWeather(String county)`

1. **Get Coordinates**: Look up county's latitude/longitude
   ```java
   double[] coords = countyCoordinates.getCoordinates(county);
   ```

2. **Validate County**: Throw exception if county not found
   ```java
   if (coords == null) {
       throw new IllegalArgumentException("County not found: " + county);
   }
   ```

3. **API Call**: Use Feign client to call OpenWeatherMap
   ```java
   return weatherApiClient.getWeather(coords[0], coords[1], apiKey, "metric");
   ```
   - `coords[0]`: Latitude
   - `coords[1]`: Longitude
   - `apiKey`: From application.properties
   - `"metric"`: Temperature in Celsius

4. **Error Handling**: Catch and wrap API errors
   ```java
   catch (Exception e) {
       throw new RuntimeException("Failed to fetch weather data", e);
   }
   ```

**Inputs**:
- `county` (String): Kenyan county name

**Outputs**:
- `WeatherResponse`: Parsed API response with weather data

**Side Effects**:
- External HTTP call to OpenWeatherMap API
- Logs weather fetch attempts and errors

**Configuration**:
```java
@Value("${weather.api.key}")
private String apiKey;
```
- API key injected from `application.properties`
- Value: `c71656801b4c444201aebdc1ba2540ef`

**Connection to Other Files**:
- **Called by**: AdvisoryService.getOrCreateAdvisory()
- **Calls**: WeatherApiClient.getWeather(), CountyCoordinates.getCoordinates()
- **Returns**: WeatherResponse (DTO)

---

#### WeatherApiClient.java

**Path**: `com.weather.advisory.WeatherApiClient`

**Purpose**: Feign client interface for declarative OpenWeatherMap API calls.

**Annotations**:
- **@FeignClient**: Marks interface as Feign client
  ```java
  @FeignClient(name = "weather-api", url = "${weather.api.url}")
  ```
  - `name`: Logical name for the client
  - `url`: Base URL from `application.properties` (`https://api.openweathermap.org/data/2.5`)

**Method**:
```java
@GetMapping("/weather")
WeatherResponse getWeather(
    @RequestParam("lat") double latitude,
    @RequestParam("lon") double longitude,
    @RequestParam("appid") String apiKey,
    @RequestParam("units") String units
);
```

**HTTP Request Generated**:
```
GET https://api.openweathermap.org/data/2.5/weather?lat=-1.2864&lon=36.8172&appid=c71656801b4c444201aebdc1ba2540ef&units=metric
```

**Parameters**:
- `lat`: Latitude coordinate
- `lon`: Longitude coordinate
- `appid`: OpenWeatherMap API key
- `units`: Temperature unit system (metric = Celsius)

**Response Mapping**:
- Feign automatically deserializes JSON response to `WeatherResponse` object
- Uses Jackson for JSON parsing

**Why Feign**:
- Eliminates manual HTTP client code
- Declarative API definition
- Automatic serialization/deserialization
- Built-in error handling
- Cleaner than RestTemplate or HttpClient

**Connection to Other Files**:
- **Called by**: WeatherService.fetchWeather()
- **Returns**: WeatherResponse (parsed from JSON)
- **External Call**: OpenWeatherMap API

---

#### WeatherResponse.java

**Path**: `com.weather.advisory.WeatherResponse`

**Purpose**: Data Transfer Object (DTO) for OpenWeatherMap API responses.

**Structure**:
```java
@JsonIgnoreProperties(ignoreUnknown = true)
public class WeatherResponse {
    private Main main;
    private List<Weather> weather;
}
```

**@JsonIgnoreProperties**:
- Ignores JSON fields not defined in this class
- Prevents errors if API returns extra fields
- Only extracts needed data

**Nested Classes**:

**Main** (Temperature and Humidity):
```java
public static class Main {
    private Double temp;      // Temperature in Celsius (metric units)
    private Double humidity;  // Humidity percentage
}
```

**Weather** (Condition Details):
```java
public static class Weather {
    private String main;        // Main condition (e.g., "Rain", "Clouds")
    private String description; // Detailed description (e.g., "light rain")
}
```

**Example API Response**:
```json
{
  "main": {
    "temp": 17.66,
    "humidity": 82,
    "pressure": 1014,
    "temp_min": 16.0,
    "temp_max": 19.0
  },
  "weather": [
    {
      "id": 803,
      "main": "Clouds",
      "description": "broken clouds",
      "icon": "04d"
    }
  ],
  "wind": { "speed": 3.5 },
  "clouds": { "all": 75 }
}
```

**What Gets Extracted**:
- `main.temp` → `WeatherResponse.main.temp`
- `main.humidity` → `WeatherResponse.main.humidity`
- `weather[0].main` → `WeatherResponse.weather.get(0).main`
- `weather[0].description` → `WeatherResponse.weather.get(0).description`

**Unused Fields** (ignored):
- pressure, temp_min, temp_max, wind, clouds, etc.

**Connection to Other Files**:
- **Returned by**: WeatherApiClient.getWeather()
- **Used by**: AdvisoryService.getOrCreateAdvisory()
- **Serialized from**: OpenWeatherMap JSON response

---

#### CountyCoordinates.java

**Path**: `com.weather.advisory.CountyCoordinates`

**Purpose**: Provides geographic coordinates (latitude/longitude) for all 47 Kenyan counties.

**Execution Flow**:
1. Static initialization block loads coordinates on application startup
2. `getCoordinates(county)` method performs HashMap lookup

**Data Structure**:
```java
private static final Map<String, double[]> COORDINATES = new HashMap<>();
```
- **Key**: County name (String)
- **Value**: `double[]` array with [latitude, longitude]

**Sample Data**:
```java
COORDINATES.put("Nairobi", new double[]{-1.2864, 36.8172});
COORDINATES.put("Mombasa", new double[]{-4.0435, 39.6682});
COORDINATES.put("Kisumu", new double[]{-0.0917, 34.7680});
// ... 44 more counties
```

**Methods**:

**getCoordinates(String county)**:
```java
public double[] getCoordinates(String county) {
    return COORDINATES.get(county);
}
```
- **Input**: County name
- **Output**: `double[]` with [lat, lon], or `null` if not found

**hasCounty(String county)**:
```java
public boolean hasCounty(String county) {
    return COORDINATES.containsKey(county);
}
```
- **Input**: County name
- **Output**: `true` if county exists, `false` otherwise

**Why Static Map**:
- County coordinates are fixed (don't change)
- Faster lookup than database query
- Loaded once at startup
- No external dependency

**All 47 Counties Supported**:
Baringo, Bomet, Bungoma, Busia, Elgeyo-Marakwet, Embu, Garissa, Homa Bay, Isiolo, Kajiado, Kakamega, Kericho, Kiambu, Kilifi, Kirinyaga, Kisii, Kisumu, Kitui, Kwale, Laikipia, Lamu, Machakos, Makueni, Mandera, Marsabit, Meru, Migori, Mombasa, Murang'a, Nairobi, Nakuru, Nandi, Narok, Nyamira, Nyandarua, Nyeri, Samburu, Siaya, Taita-Taveta, Tana River, Tharaka-Nithi, Trans-Nzoia, Turkana, Uasin Gishu, Vihiga, Wajir, West Pokot

**Connection to Other Files**:
- **Called by**: WeatherService.fetchWeather()
- **Used for**: Translating county names to API-compatible coordinates

---

### 3. SMS Subscription Management

#### Subscription.java

**Path**: `com.weather.advisory.Subscription`

**Purpose**: MongoDB document model representing an SMS subscription.

**MongoDB Mapping**:
```java
@Document(collection = "subscriptions")
```
- **Collection Name**: `subscriptions`
- **Primary Key**: `@Id String id`

**Fields**:
- `id`: Unique identifier (MongoDB ObjectId)
- `phoneNumber`: Kenyan phone number (e.g., "0712345678" or "+254712345678")
- `county`: Subscribed county name
- `isActive`: Subscription status (true = active, false = unsubscribed)
- `subscribedAt`: Timestamp of subscription creation

**Data Lifecycle**:
1. **Create**: New subscription when user subscribes
2. **Read**: Check for existing subscription before creating
3. **Update**: Set `isActive = false` on unsubscribe
4. **No Delete**: Subscriptions kept for audit trail

**Why MongoDB**:
- Simple document structure
- No complex relationships
- Easy querying by phone number and county
- Flexible for future expansion (e.g., notification preferences)

**Connection to Other Files**:
- **Used by**: SubscriptionService, SubscriptionRepository
- **Stored in**: MongoDB `subscriptions` collection

---

#### SubscriptionRepository.java

**Path**: `com.weather.advisory.SubscriptionRepository`

**Purpose**: Data access layer for Subscription entities.

**Key Methods**:

**findByPhoneNumberAndCounty**:
```java
Optional<Subscription> findByPhoneNumberAndCounty(String phoneNumber, String county)
```

**Query Translation**:
```mongodb
db.subscriptions.find({
  phoneNumber: "0712345678",
  county: "Nairobi"
}).limit(1)
```

**Purpose**: Check if user is already subscribed to a county.

**findByCountyAndIsActiveTrue**:
```java
List<Subscription> findByCountyAndIsActiveTrue(String county)
```

**Query Translation**:
```mongodb
db.subscriptions.find({
  county: "Nairobi",
  isActive: true
})
```

**Purpose**: Get all active subscribers for a county (for bulk SMS sending).

**Connection to Other Files**:
- **Called by**: SubscriptionService
- **Extends**: MongoRepository (provides CRUD operations)

---

#### SubscriptionService.java

**Path**: `com.weather.advisory.SubscriptionService`

**Purpose**: Business logic for SMS subscription management with Kenyan phone validation.

**Method**: `subscribe(String phoneNumber, String county)`

**Execution Flow**:

1. **Validate Phone Number**:
   ```java
   if (!isValidKenyanPhone(phoneNumber)) {
       throw new IllegalArgumentException("Invalid Kenyan phone number");
   }
   ```
   - Validates format: `07XX`, `01XX`, or `+254XXX`
   - Uses regex: `^(\+254|0)[17]\d{8}$`

2. **Check Existing Subscription**:
   ```java
   Optional<Subscription> existing = subscriptionRepository.findByPhoneNumberAndCounty(phoneNumber, county);
   if (existing.isPresent() && existing.get().isActive()) {
       return existing.get(); // Already subscribed
   }
   ```

3. **Create New Subscription**:
   ```java
   Subscription subscription = new Subscription();
   subscription.setPhoneNumber(phoneNumber);
   subscription.setCounty(county);
   subscription.setActive(true);
   subscription.setSubscribedAt(LocalDateTime.now());
   ```

4. **Save to Database**:
   ```java
   Subscription saved = subscriptionRepository.save(subscription);
   ```

5. **Send Confirmation SMS** (simulated):
   ```java
   simulateSendSMS(phoneNumber, "You are now subscribed to weather alerts for " + county + " county.");
   ```

**Method**: `unsubscribe(String phoneNumber, String county)`

**Execution Flow**:

1. **Find Subscription**:
   ```java
   Optional<Subscription> subscription = subscriptionRepository.findByPhoneNumberAndCounty(phoneNumber, county);
   ```

2. **Validate Exists**:
   ```java
   if (subscription.isEmpty()) {
       throw new IllegalArgumentException("No subscription found");
   }
   ```

3. **Deactivate** (soft delete):
   ```java
   Subscription sub = subscription.get();
   sub.setActive(false);
   subscriptionRepository.save(sub);
   ```

4. **Send Confirmation SMS** (simulated):
   ```java
   simulateSendSMS(phoneNumber, "You have been unsubscribed from weather alerts for " + county + " county.");
   ```

**Phone Validation Logic**:

**Method**: `isValidKenyanPhone(String phone)`

**Regex**: `^(\+254|0)[17]\d{8}$`

**Valid Formats**:
- `0712345678` (Safaricom)
- `0112345678` (Airtel)
- `+254712345678` (International format)

**Invalid Formats**:
- `712345678` (missing prefix)
- `0812345678` (invalid network code)
- `07123456` (too short)

**SMS Simulation**:

**Method**: `simulateSendSMS(String phoneNumber, String message)`

**Current Behavior**:
- Logs SMS details to console
- No actual SMS sent

**Logs Output**:
```
SMS SIMULATION
To: 0712345678
Message: You are now subscribed to weather alerts for Nairobi county.
Status: SMS would be sent via Africa's Talking or similar service
==================================================
```

**Future Integration**:
```java
// TODO: Integrate with actual SMS provider (Africa's Talking, Twilio, etc.)
// afrikasTalkingClient.sendSMS(phoneNumber, message);
```

**Connection to Other Files**:
- **Called by**: SubscriptionController
- **Calls**: SubscriptionRepository
- **Uses**: Subscription entity

---

#### SubscriptionController.java

**Path**: `com.weather.advisory.SubscriptionController`

**Purpose**: REST API endpoints for SMS subscription management.

**Endpoint 1: Subscribe**

```java
@PostMapping("/subscribe")
public ResponseEntity<?> subscribe(@Valid @RequestBody SubscriptionRequest request)
```

**HTTP Method**: POST  
**URL**: `/api/subscribe`  
**Content-Type**: application/json

**Request Body**:
```json
{
  "phoneNumber": "0712345678",
  "county": "Nairobi"
}
```

**Validation**:
- `@Valid`: Triggers Jakarta Bean Validation
- `@NotBlank`: Ensures fields are not null or empty

**Execution Flow**:

1. **Log Request**:
   ```java
   log.info("Subscription request: {} for county {}", request.getPhoneNumber(), request.getCounty());
   ```

2. **Call Service**:
   ```java
   Subscription subscription = subscriptionService.subscribe(
       request.getPhoneNumber(),
       request.getCounty()
   );
   ```

3. **Success Response** (HTTP 200):
   ```json
   {
     "status": "success",
     "message": "Successfully subscribed to Nairobi alerts"
   }
   ```

4. **Error Responses**:
   - **IllegalArgumentException** → HTTP 400
     ```json
     {
       "status": "error",
       "message": "Invalid Kenyan phone number"
     }
     ```
   - **Exception** → HTTP 500
     ```json
     {
       "status": "error",
       "message": "Failed to process subscription"
     }
     ```

**Endpoint 2: Unsubscribe**

```java
@PostMapping("/unsubscribe")
public ResponseEntity<?> unsubscribe(@Valid @RequestBody UnsubscribeRequest request)
```

**HTTP Method**: POST  
**URL**: `/api/unsubscribe`

**Request Body**:
```json
{
  "phoneNumber": "0712345678",
  "county": "Nairobi"
}
```

**Response** (HTTP 200):
```json
{
  "status": "success",
  "message": "Successfully unsubscribed from Nairobi alerts"
}
```

**Inner Classes (DTOs)**:

**SubscriptionRequest**:
```java
public static class SubscriptionRequest {
    @NotBlank(message = "Phone number is required")
    private String phoneNumber;
    
    @NotBlank(message = "County is required")
    private String county;
}
```

**SubscriptionResponse**:
```java
public static class SubscriptionResponse {
    private String status;  // "success" or "error"
    private String message; // Descriptive message
}
```

**Connection to Other Files**:
- **Called by**: Frontend SmsSubscription.jsx component
- **Calls**: SubscriptionService.subscribe(), SubscriptionService.unsubscribe()
- **Returns**: SubscriptionResponse (JSON)

---

### 4. Configuration

#### WebConfig.java

**Path**: `com.weather.advisory.WebConfig`

**Purpose**: Global CORS configuration for all API endpoints.

**Annotation**:
```java
@Configuration
public class WebConfig implements WebMvcConfigurer
```

**CORS Mapping**:
```java
registry.addMapping("/api/**")
    .allowedOrigins("http://localhost:5173", "http://localhost:3000", "http://localhost:8081", "http://localhost:8082")
    .allowedMethods("GET", "POST", "PUT", "DELETE", "OPTIONS")
    .allowedHeaders("*")
    .allowCredentials(true);
```

**Configuration Breakdown**:
- **addMapping("/api/**")**: Apply CORS to all `/api` endpoints
- **allowedOrigins**: Frontend development server ports
- **allowedMethods**: Permitted HTTP methods
- **allowedHeaders("*")**: Allow all request headers
- **allowCredentials(true)**: Allow cookies/credentials

**Why CORS**:
- Frontend and backend run on different ports (8081 and 8080)
- Browser blocks cross-origin requests by default
- CORS headers instruct browser to allow these requests

**Without CORS**:
```
Access to XMLHttpRequest at 'http://localhost:8080/api/advisory/Nairobi' 
from origin 'http://localhost:8081' has been blocked by CORS policy
```

**Connection to Other Files**:
- **Applies to**: All controllers with `/api/**` mappings
- **Alternative**: `@CrossOrigin` annotations on individual controllers (also present)

---

#### application.properties

**Path**: `src/main/resources/application.properties`

**Purpose**: External configuration for database, API keys, and server settings.

**MongoDB Configuration**:
```properties
spring.data.mongodb.uri=mongodb://localhost:27017/weather_advisory
spring.data.mongodb.database=weather_advisory
```
- **URI**: MongoDB connection string (local instance)
- **Database**: Database name (`weather_advisory`)

**OpenWeatherMap API Configuration**:
```properties
weather.api.key=c71656801b4c444201aebdc1ba2540ef
weather.api.url=https://api.openweathermap.org/data/2.5
```
- **API Key**: Free tier key for OpenWeatherMap
- **API URL**: Base URL for weather API endpoints

**Server Configuration**:
```properties
server.port=8080
```
- Backend listens on port 8080

**CORS Configuration** (redundant with WebConfig):
```properties
spring.web.cors.allowed-origins=http://localhost:5173,http://localhost:3000
```

**Logging Configuration**:
```properties
logging.level.com.weather.advisory=DEBUG
logging.level.org.springframework.web=INFO
```
- **DEBUG**: Detailed logs for application code
- **INFO**: Standard logs for Spring framework

**Property Injection Example**:
```java
@Value("${weather.api.key}")
private String apiKey;
```

**Connection to Other Files**:
- **Used by**: All Spring-managed beans
- **Injected into**: WeatherService (API key), WeatherApiClient (API URL)

---

## API Endpoints

### Advisory API

#### GET /api/advisory/{county}

**Description**: Fetch weather advisory for a Kenyan county.

**URL Pattern**: `http://localhost:8080/api/advisory/{county}`

**Method**: GET

**Path Parameters**:
- `county` (String, required): Kenyan county name

**Request Example**:
```bash
curl http://localhost:8080/api/advisory/Nairobi
```

**Response (HTTP 200)**:
```json
{
  "id": "67890abc123def456",
  "county": "Nairobi",
  "weatherCondition": "Clouds",
  "temperature": 17.66,
  "humidity": 82.0,
  "advisoryText": "Cool temperatures. Good for crops like potatoes, carrots, and leafy greens. High humidity levels increase fungal disease risk. Monitor crops for signs of mildew or rot. Ensure good air circulation. Cloudy conditions reduce heat stress on crops. Good time for transplanting and field work. Always check soil moisture before irrigation. Inspect crops regularly for pests and diseases.",
  "createdAt": "2025-12-16T10:30:00"
}
```

**Error Responses**:
- **HTTP 400 Bad Request**: Invalid county name
- **HTTP 500 Internal Server Error**: API failure or system error

---

### Subscription API

#### POST /api/subscribe

**Description**: Subscribe phone number to county weather alerts.

**URL**: `http://localhost:8080/api/subscribe`

**Method**: POST

**Headers**:
```
Content-Type: application/json
```

**Request Body**:
```json
{
  "phoneNumber": "0712345678",
  "county": "Nairobi"
}
```

**Validation Rules**:
- `phoneNumber`: Must match Kenyan format (`^(\+254|0)[17]\d{8}$`)
- `county`: Must be one of 47 Kenyan counties

**Response (HTTP 200)**:
```json
{
  "status": "success",
  "message": "Successfully subscribed to Nairobi alerts"
}
```

**Error Response (HTTP 400)**:
```json
{
  "status": "error",
  "message": "Invalid Kenyan phone number. Expected format: 07XX or 01XX or +254"
}
```

---

#### POST /api/unsubscribe

**Description**: Unsubscribe phone number from county alerts.

**URL**: `http://localhost:8080/api/unsubscribe`

**Method**: POST

**Request Body**:
```json
{
  "phoneNumber": "0712345678",
  "county": "Nairobi"
}
```

**Response (HTTP 200)**:
```json
{
  "status": "success",
  "message": "Successfully unsubscribed from Nairobi alerts"
}
```

**Error Response (HTTP 400)**:
```json
{
  "status": "error",
  "message": "No subscription found for this phone number and county"
}
```

---

## Data Flow

### End-to-End Advisory Flow

**User Action**: Select county "Nairobi" on frontend

**Step 1: Frontend Request**
```javascript
fetch('http://localhost:8080/api/advisory/Nairobi')
```

**Step 2: Controller Receives Request**
```java
AdvisoryController.getAdvisory("Nairobi")
```
- Logs request
- Calls AdvisoryService

**Step 3: Service Checks Cache**
```java
AdvisoryService.getOrCreateAdvisory("Nairobi")
```
- Queries MongoDB for recent advisory (< 30 minutes)
- If found, return cached advisory → **END**
- If not found, continue to Step 4

**Step 4: Fetch Fresh Weather Data**
```java
WeatherService.fetchWeather("Nairobi")
```
- Looks up coordinates: `[-1.2864, 36.8172]`
- Calls WeatherApiClient

**Step 5: External API Call**
```java
WeatherApiClient.getWeather(-1.2864, 36.8172, apiKey, "metric")
```
- HTTP GET to OpenWeatherMap:
  ```
  GET https://api.openweathermap.org/data/2.5/weather?lat=-1.2864&lon=36.8172&appid=c71656801b4c444201aebdc1ba2540ef&units=metric
  ```
- Receives JSON response
- Feign deserializes to WeatherResponse

**Step 6: Generate Advisory Text**
```java
AdvisoryService.generateFarmingAdvisory(17.66, 82, "Clouds", "broken clouds")
```
- Applies temperature rules (15-20°C range)
- Applies humidity rules (> 80% warning)
- Applies weather condition rules (Clouds)
- Concatenates advisory text

**Step 7: Save to MongoDB**
```java
advisoryRepository.save(advisory)
```
- Inserts document into `advisories` collection
- MongoDB generates ObjectId for `_id` field

**Step 8: Return Response**
```java
ResponseEntity.ok(advisory)
```
- Serializes Advisory to JSON
- Sends HTTP 200 response to frontend

**Step 9: Frontend Renders**
- WeatherAdvisory.jsx receives JSON
- Extracts temperature, humidity, condition
- Displays in UI cards
- Shows advisory text

**Total Time**: ~500-1000ms (first call), ~50ms (cached)

---

### Subscription Flow

**User Action**: Enter phone "0712345678", select "Nairobi", click "Subscribe"

**Step 1: Frontend Request**
```javascript
fetch('http://localhost:8080/api/subscribe', {
  method: 'POST',
  body: JSON.stringify({ phoneNumber: "0712345678", county: "Nairobi" })
})
```

**Step 2: Controller Validates Request**
```java
SubscriptionController.subscribe(request)
```
- Jakarta Bean Validation runs
- Checks `@NotBlank` constraints

**Step 3: Service Validates Phone**
```java
SubscriptionService.subscribe("0712345678", "Nairobi")
```
- Regex validation: `^(\+254|0)[17]\d{8}$`
- Passes ✓

**Step 4: Check Existing Subscription**
```java
subscriptionRepository.findByPhoneNumberAndCounty("0712345678", "Nairobi")
```
- MongoDB query:
  ```mongodb
  db.subscriptions.find({ phoneNumber: "0712345678", county: "Nairobi" })
  ```
- If found and active, return existing → **END**
- If not found, continue to Step 5

**Step 5: Create Subscription**
```java
Subscription subscription = new Subscription();
subscription.setPhoneNumber("0712345678");
subscription.setCounty("Nairobi");
subscription.setActive(true);
subscription.setSubscribedAt(LocalDateTime.now());
```

**Step 6: Save to MongoDB**
```java
subscriptionRepository.save(subscription)
```
- Inserts document into `subscriptions` collection

**Step 7: Send SMS (Simulated)**
```java
simulateSendSMS("0712345678", "You are now subscribed to weather alerts for Nairobi county.")
```
- Logs to console (no actual SMS sent)

**Step 8: Return Success**
```java
ResponseEntity.ok(new SubscriptionResponse("success", "Successfully subscribed to Nairobi alerts"))
```

**Step 9: Frontend Shows Toast**
- Success toast notification
- "You will receive SMS alerts for Nairobi county"

---

## MongoDB Collections

### advisories Collection

**Purpose**: Store weather advisories with timestamps.

**Document Structure**:
```json
{
  "_id": ObjectId("67890abc123def456"),
  "county": "Nairobi",
  "weatherCondition": "Clouds",
  "temperature": 17.66,
  "humidity": 82.0,
  "advisoryText": "Cool temperatures. Good for crops like potatoes...",
  "createdAt": ISODate("2025-12-16T10:30:00.000Z")
}
```

**Indexes** (recommended):
```javascript
db.advisories.createIndex({ county: 1, createdAt: -1 })
```
- Optimizes `findTopByCountyOrderByCreatedAtDesc` query

**Data Growth**:
- New advisory every 30+ minutes per county
- 47 counties × 48 advisories/day = 2,256 documents/day
- ~67,680 documents/month
- Consider TTL index for automatic cleanup:
  ```javascript
  db.advisories.createIndex({ createdAt: 1 }, { expireAfterSeconds: 2592000 }) // 30 days
  ```

---

### subscriptions Collection

**Purpose**: Store SMS subscription records.

**Document Structure**:
```json
{
  "_id": ObjectId("12345def678abc901"),
  "phoneNumber": "0712345678",
  "county": "Nairobi",
  "isActive": true,
  "subscribedAt": ISODate("2025-12-16T09:00:00.000Z")
}
```

**Indexes** (recommended):
```javascript
db.subscriptions.createIndex({ phoneNumber: 1, county: 1 }, { unique: true })
db.subscriptions.createIndex({ county: 1, isActive: 1 })
```

**Query Patterns**:
- **Find subscription**: `{ phoneNumber, county }`
- **Find active subscribers**: `{ county, isActive: true }`

**Data Lifecycle**:
- **Create**: On subscribe
- **Update**: Set `isActive: false` on unsubscribe
- **No Delete**: Keep for audit trail

---

## External Integrations

### OpenWeatherMap API

**API Used**: Current Weather Data API (Free Tier)

**Endpoint**: 
```
GET https://api.openweathermap.org/data/2.5/weather
```

**Parameters**:
- `lat`: Latitude (e.g., -1.2864)
- `lon`: Longitude (e.g., 36.8172)
- `appid`: API key
- `units`: "metric" (Celsius)

**Rate Limits** (Free Tier):
- 60 calls/minute
- 1,000,000 calls/month

**Response Time**: ~200-500ms

**Error Handling**:
- Network errors → RuntimeException
- Invalid coordinates → API returns error
- Rate limit exceeded → HTTP 429

**Caching Strategy**:
- 30-minute advisory TTL reduces API calls
- 47 counties × 2 calls/hour = 94 calls/hour
- Well within free tier limits

---

## Build and Run

### Prerequisites
- Java 17+
- Maven 3.6+
- MongoDB 4.4+ (running on localhost:27017)

### Build
```bash
cd backend
mvn clean compile
```

### Run
```bash
mvn spring-boot:run
```

### Test API
```bash
# Test advisory endpoint
curl http://localhost:8080/api/advisory/Nairobi

# Test subscription endpoint
curl -X POST http://localhost:8080/api/subscribe \
  -H "Content-Type: application/json" \
  -d '{"phoneNumber":"0712345678","county":"Nairobi"}'
```

---

## Dependencies (pom.xml)

```xml
<dependencies>
    <!-- Spring Boot Web -->
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-web</artifactId>
    </dependency>
    
    <!-- MongoDB -->
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-data-mongodb</artifactId>
    </dependency>
    
    <!-- Feign Client -->
    <dependency>
        <groupId>org.springframework.cloud</groupId>
        <artifactId>spring-cloud-starter-openfeign</artifactId>
    </dependency>
    
    <!-- Validation -->
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-validation</artifactId>
    </dependency>
    
    <!-- Lombok -->
    <dependency>
        <groupId>org.projectlombok</groupId>
        <artifactId>lombok</artifactId>
    </dependency>
</dependencies>
```

---

## Maintenance Notes

### Future Enhancements

1. **SMS Integration**:
   - Replace `simulateSendSMS` with Africa's Talking or Twilio client
   - Add SMS delivery status tracking

2. **Advisory Caching**:
   - Implement Redis for distributed caching
   - Reduce MongoDB queries

3. **Scheduler**:
   - Add `@Scheduled` method to generate advisories periodically
   - Send SMS to all active subscribers

4. **Error Handling**:
   - Implement global `@ControllerAdvice` for consistent error responses
   - Add custom exception classes

5. **API Versioning**:
   - Use `/api/v1/advisory` pattern
   - Support multiple API versions

6. **Security**:
   - Add API key authentication
   - Implement rate limiting
   - Protect endpoints with Spring Security

7. **Monitoring**:
   - Add Spring Boot Actuator
   - Integrate with Prometheus/Grafana
   - Log OpenWeatherMap API usage

---

**End of Backend Documentation**

