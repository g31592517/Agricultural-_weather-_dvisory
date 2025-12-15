#!/bin/bash

# Quick Start Script for Agricultural Weather Advisory System
# This script helps you run the backend and frontend easily

echo "=========================================="
echo "Agricultural Weather Advisory System"
echo "Quick Start Helper"
echo "=========================================="
echo ""

# Function to check if MongoDB is running
check_mongodb() {
    if pgrep -x mongod > /dev/null; then
        echo "✅ MongoDB is running"
        return 0
    else
        echo "❌ MongoDB is not running"
        echo ""
        echo "Start MongoDB with one of these commands:"
        echo "  sudo systemctl start mongod"
        echo "  OR"
        echo "  docker run -d -p 27017:27017 --name mongodb mongo:latest"
        return 1
    fi
}

# Function to start backend
start_backend() {
    echo ""
    echo "Starting Spring Boot Backend..."
    echo "=========================================="
    cd "/home/gohon/Desktop/Weather advisoory/backend"

    if [ ! -d "target" ]; then
        echo "Building backend for the first time..."
        mvn clean install
    fi

    echo ""
    echo "Backend will run on: http://localhost:8080"
    echo "Press Ctrl+C to stop"
    echo ""
    mvn spring-boot:run
}

# Function to start frontend
start_frontend() {
    echo ""
    echo "Starting React Frontend..."
    echo "=========================================="
    cd "/home/gohon/Desktop/Weather advisoory/fronted/farm-weather-guide"

    if [ ! -d "node_modules" ]; then
        echo "Installing dependencies..."
        bun install || npm install
    fi

    echo ""
    echo "Frontend will run on: http://localhost:5173"
    echo "Press Ctrl+C to stop"
    echo ""
    bun run dev || npm run dev
}

# Main menu
echo "What would you like to do?"
echo ""
echo "1. Check MongoDB status"
echo "2. Start Backend (Spring Boot)"
echo "3. Start Frontend (React)"
echo "4. Start Both (in separate terminals)"
echo "5. Exit"
echo ""
read -p "Enter your choice (1-5): " choice

case $choice in
    1)
        check_mongodb
        ;;
    2)
        check_mongodb
        if [ $? -eq 0 ]; then
            start_backend
        else
            echo ""
            echo "Please start MongoDB first!"
        fi
        ;;
    3)
        start_frontend
        ;;
    4)
        check_mongodb
        if [ $? -eq 0 ]; then
            echo ""
            echo "Opening backend in new terminal..."
            gnome-terminal -- bash -c "cd '/home/gohon/Desktop/Weather advisoory/backend' && mvn spring-boot:run; exec bash" 2>/dev/null || \
            xterm -e "cd '/home/gohon/Desktop/Weather advisoory/backend' && mvn spring-boot:run; exec bash" 2>/dev/null || \
            konsole -e "cd '/home/gohon/Desktop/Weather advisoory/backend' && mvn spring-boot:run; exec bash" 2>/dev/null || \
            echo "Could not open new terminal. Please run backend manually."

            echo "Waiting 5 seconds for backend to start..."
            sleep 5

            echo "Opening frontend in new terminal..."
            gnome-terminal -- bash -c "cd '/home/gohon/Desktop/Weather advisoory/fronted/farm-weather-guide' && bun run dev; exec bash" 2>/dev/null || \
            xterm -e "cd '/home/gohon/Desktop/Weather advisoory/fronted/farm-weather-guide' && bun run dev; exec bash" 2>/dev/null || \
            konsole -e "cd '/home/gohon/Desktop/Weather advisoory/fronted/farm-weather-guide' && bun run dev; exec bash" 2>/dev/null || \
            echo "Could not open new terminal. Please run frontend manually."

            echo ""
            echo "✅ Both services should be starting!"
            echo "Backend: http://localhost:8080"
            echo "Frontend: http://localhost:5173"
        else
            echo ""
            echo "Please start MongoDB first!"
        fi
        ;;
    5)
        echo "Goodbye!"
        exit 0
        ;;
    *)
        echo "Invalid choice. Please run the script again."
        exit 1
        ;;
esac

