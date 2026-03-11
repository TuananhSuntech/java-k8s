# ============================================================
# Stage 1: BUILD — Biên dịch source code thành file .jar
# ============================================================

# FROM → Chọn base image (image gốc) để build
# maven:3.9-eclipse-temurin-17 = image có sẵn Maven 3.9 + JDK 17
# AS build = đặt tên stage này là "build" (dùng để tham chiếu ở stage sau)
FROM maven:3.9-eclipse-temurin-17 AS build

# WORKDIR → Đặt thư mục làm việc bên trong container
# Tất cả lệnh sau sẽ chạy trong /app
WORKDIR /app

# COPY pom.xml → Copy file pom.xml từ máy local vào container
# Copy riêng pom.xml trước để tận dụng Docker cache cho dependencies
COPY pom.xml .

# RUN → Chạy lệnh bên trong container
# mvn dependency:go-offline = tải hết dependencies về trước
# Lợi ích: nếu chỉ sửa code (không sửa pom.xml), Docker dùng cache layer này
#           → không cần tải lại dependencies → build NHANH hơn
RUN mvn dependency:go-offline

# COPY src → Copy toàn bộ source code vào container
COPY src ./src

# RUN mvn package → Build project thành file .jar
# -DskipTests = bỏ qua chạy test (để build nhanh hơn)
# Kết quả: file .jar trong /app/target/
RUN mvn package -DskipTests

# ============================================================
# Stage 2: RUN — Chạy app từ file .jar đã build
# ============================================================

# FROM → Dùng image nhẹ hơn, chỉ có JRE (không cần JDK + Maven nữa)
# eclipse-temurin:17-jre ~ 200MB (thay vì maven image ~ 800MB)
# → Image cuối cùng nhỏ hơn nhiều
FROM eclipse-temurin:17-jre

# WORKDIR → Thư mục làm việc cho stage này
WORKDIR /app

# COPY --from=build → Copy file .jar từ stage "build" sang stage hiện tại
# /app/target/*.jar = file jar đã build ở stage 1
# app.jar = đổi tên thành app.jar cho gọn
COPY --from=build /app/target/*.jar app.jar

# EXPOSE → Khai báo container lắng nghe port 8080
# Đây chỉ là metadata (tài liệu), không thực sự mở port
# Port thật sự được mở khi chạy: docker run -p 8080:8080
EXPOSE 8080

# ENTRYPOINT → Lệnh chạy khi container khởi động
# java -jar app.jar = chạy Spring Boot app
ENTRYPOINT ["java", "-jar", "app.jar"]

# ============================================================
# Tại sao dùng Multi-stage build (2 stage)?
# Stage 1 (build): có Maven + JDK (~800MB) → chỉ để build
# Stage 2 (run):   chỉ có JRE (~200MB) → chạy app
# → Image cuối cùng NHỎ hơn (~415MB thay vì ~1GB)
# → Không chứa source code, Maven → AN TOÀN hơn
# ============================================================
