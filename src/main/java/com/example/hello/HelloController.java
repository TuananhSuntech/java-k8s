package com.example.hello;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.*;

import java.io.IOException;
import java.nio.file.*;
import java.time.LocalDateTime;

@RestController
public class HelloController {

    @Value("${APP_MESSAGE:Hello World}")
    private String message;

    @Value("${APP_ENV:dev}")
    private String env;

    @Value("${APP_VERSION:unknown}")
    private String version;

    @Value("${DB_PASSWORD:none}")
    private String dbPassword;

    // Thư mục lưu dữ liệu — sẽ mount Persistent Volume vào đây
    private static final String DATA_DIR = "/app/data";

    @GetMapping("/")
    public String hello() {
        return message + " | env=" + env + " | version=" + version;
    }

    // POST /write?text=hello → ghi text vào file trong PV
    @PostMapping("/write")
    public String write(@RequestParam String text) throws IOException {
        Path dir = Paths.get(DATA_DIR);
        if (!Files.exists(dir)) {
            Files.createDirectories(dir);
        }
        Path file = dir.resolve("notes.txt");
        String line = LocalDateTime.now() + " | " + text + "\n";
        Files.writeString(file, line, StandardOpenOption.CREATE, StandardOpenOption.APPEND);
        return "Written: " + line;
    }

    // GET /read → đọc nội dung file từ PV
    @GetMapping("/read")
    public String read() throws IOException {
        Path file = Paths.get(DATA_DIR, "notes.txt");
        if (!Files.exists(file)) {
            return "No data yet. POST /write?text=hello to write something.";
        }
        return Files.readString(file);
    }

    @GetMapping("/secret")
    public String secret() {
        String masked = dbPassword.substring(0, 3) + "***";
        return "DB_PASSWORD=" + masked;
    }

    @GetMapping("/health")
    public String health() {
        return "OK";
    }
}
