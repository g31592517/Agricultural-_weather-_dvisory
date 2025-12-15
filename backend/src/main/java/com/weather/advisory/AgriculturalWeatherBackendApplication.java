package com.weather.advisory;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.cloud.openfeign.EnableFeignClients;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

import java.io.File;
import java.io.IOException;

@SpringBootApplication
@EnableFeignClients
public class AgriculturalWeatherBackendApplication {
    public static void main(String[] args) {
        SpringApplication.run(AgriculturalWeatherBackendApplication.class, args);
    }
}

@Component
class FrontendLauncher {

    @EventListener(ApplicationReadyEvent.class)
    public void startFrontend() {
        new Thread(() -> {
            try {
                String frontendPath = new File("../fronted/farm-weather-guide").getAbsolutePath();
                File frontendDir = new File(frontendPath);

                if (!frontendDir.exists()) {
                    System.err.println("❌ Frontend directory not found at: " + frontendPath);
                    return;
                }

                System.out.println("🚀 Starting frontend server at: " + frontendPath);

                ProcessBuilder pb = new ProcessBuilder();
                pb.directory(frontendDir);
                pb.inheritIO();

                // Use npm to run the dev server
                pb.command("npm", "run", "dev");
                Process process = pb.start();

                System.out.println("✅ Frontend server started successfully");
                System.out.println("🌐 Frontend: http://localhost:5173");
                System.out.println("🔧 Backend:  http://localhost:8080");

                // Keep the process alive
                Runtime.getRuntime().addShutdownHook(new Thread(() -> {
                    System.out.println("🛑 Shutting down frontend server...");
                    process.destroy();
                }));

            } catch (IOException e) {
                System.err.println("❌ Failed to start frontend: " + e.getMessage());
            }
        }).start();
    }
}

