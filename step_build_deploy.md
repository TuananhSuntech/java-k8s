# Step by Step: Build & Deploy Spring Boot to Kubernetes

## Prerequisites
- Docker Desktop installed (with Kubernetes enabled)
- Java 17+, Maven installed (optional, Dockerfile handles build)

---

## Step 1: Verify Kubernetes is running
```bash
kubectl cluster-info
# Hiển thị thông tin cluster K8s (địa chỉ API server, CoreDNS...)
# Nếu lỗi → K8s chưa bật trong Docker Desktop

kubectl get nodes
# Liệt kê tất cả Node (máy chủ) trong cluster
# Docker Desktop chỉ có 1 node: "docker-desktop"
```

## Step 2: Build Docker image
```bash
cd ~/project/java-k8s
# Di chuyển vào thư mục project

docker build -t hello-k8s:1.0.0 .
# docker build    = đóng gói app thành Docker image
# -t hello-k8s    = đặt tên image là "hello-k8s"
# :1.0.0          = đặt tag (version) là "1.0.0"
# .               = dùng Dockerfile ở thư mục hiện tại
```

## Step 3: Verify image
```bash
docker images hello-k8s
# Liệt kê tất cả image có tên "hello-k8s"
# Kiểm tra image đã build thành công chưa (xem SIZE, CREATED)
```

## Step 4: Deploy to Kubernetes
```bash
kubectl apply -f k8s/deployment.yaml
# kubectl apply   = tạo hoặc cập nhật resource trên K8s
# -f              = đọc config từ file
# deployment.yaml = file định nghĩa Deployment (số Pod, image, health check...)

kubectl apply -f k8s/service.yaml
# Tạo Service = cổng vào để truy cập app từ bên ngoài
# Service sẽ load balance traffic đến các Pod
```

## Step 5: Check pods status
```bash
kubectl get pods
# Liệt kê tất cả Pod đang chạy
# READY 1/1   = container trong Pod đã sẵn sàng
# STATUS Running = Pod đang chạy bình thường
# RESTARTS 0  = chưa bị restart lần nào (app ổn định)
```
Wait until STATUS = `Running` and READY = `1/1`

## Step 6: Test the app
```bash
curl http://localhost:30080
# Gửi HTTP GET request đến app qua NodePort 30080
# Kết quả mong đợi: "Hello World from Kubernetes!"
```
Or open browser: http://localhost:30080

---

## Useful Commands

### View logs
```bash
kubectl logs <pod-name>
# Xem log của 1 Pod (thay <pod-name> bằng tên Pod thật, lấy từ kubectl get pods)
# Giống như xem console output của app

kubectl logs -f <pod-name>
# -f = follow, xem log realtime (giống tail -f)
# Nhấn Ctrl+C để thoát
```

### Scale (change number of pods)
```bash
kubectl scale deployment hello-k8s --replicas=3
# scale          = thay đổi số lượng Pod
# --replicas=3   = tăng lên 3 Pod (từ 2 → 3)
# K8s sẽ tự tạo thêm 1 Pod mới

kubectl get pods
# Kiểm tra: sẽ thấy 3 Pod đang chạy
```

### Update app (rolling update)
```bash
# 1. Sửa code (ví dụ: đổi "Hello World" → "Hello K8s v2")

# 2. Build lại image với tag mới
docker build -t hello-k8s:1.1.0 .
# Tag mới 1.1.0 để phân biệt với version cũ 1.0.0

# 3. Cập nhật Deployment dùng image mới
kubectl set image deployment/hello-k8s hello-k8s=hello-k8s:1.1.0
# K8s sẽ rolling update: tạo Pod mới (1.1.0) → xóa Pod cũ (1.0.0)
# App KHÔNG bị downtime trong quá trình update

# 4. Theo dõi quá trình update
kubectl rollout status deployment/hello-k8s
# Hiển thị tiến trình: "1 out of 2 new replicas have been updated..."
# Khi xong: "deployment hello-k8s successfully rolled out"
```

### Rollback
```bash
kubectl rollout undo deployment/hello-k8s
# Quay lại version trước đó (1.1.0 → 1.0.0)
# Dùng khi version mới bị lỗi, cần rollback nhanh
```

### Describe (debug info)
```bash
kubectl describe pod <pod-name>
# Xem chi tiết 1 Pod: events, trạng thái container, lý do lỗi
# Rất hữu ích khi Pod bị CrashLoopBackOff hoặc không start được

kubectl describe service hello-k8s
# Xem chi tiết Service: IP, port, danh sách Pod endpoints
# Kiểm tra Service có đang trỏ đúng đến Pod không

kubectl describe deployment hello-k8s
# Xem chi tiết Deployment: strategy, replicas, events
# Kiểm tra quá trình rolling update
```

### Get all resources
```bash
kubectl get all
# Liệt kê TẤT CẢ resource: Pod, Service, Deployment, ReplicaSet
# Cái nhìn tổng quan về mọi thứ đang chạy trên cluster
```

### Delete everything
```bash
kubectl delete -f k8s/service.yaml
# Xóa Service → không truy cập được app từ bên ngoài nữa

kubectl delete -f k8s/deployment.yaml
# Xóa Deployment → K8s sẽ xóa tất cả Pod liên quan
# App hoàn toàn bị gỡ khỏi cluster
```
