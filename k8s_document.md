# Kubernetes (K8s) Complete Document

## Mục lục
- [Phần 1: Cơ bản (Bài 1-6)](#phần-1-cơ-bản)
- [Phần 2: Trung bình (Bài 7-10)](#phần-2-trung-bình)
- [Phần 3: Nâng cao (Bài 11-14)](#phần-3-nâng-cao)
- [Phần 4: Chuyên sâu (Bài 15-20)](#phần-4-chuyên-sâu)
- [Phần 5: Production (Bài 21-23)](#phần-5-production)

---

# Phần 1: Cơ bản

## Bài 1: Kubernetes là gì?

Kubernetes = hệ thống **tự động quản lý các container** (Docker) trên nhiều máy chủ.

### Các thành phần chính

| Khái niệm | Giải thích |
|---|---|
| **Pod** | Đơn vị nhỏ nhất, chứa 1 hoặc nhiều container |
| **Deployment** | Quản lý Pod: tạo, update, rollback |
| **Service** | Cổng vào để truy cập Pod từ bên ngoài |
| **Node** | 1 máy chủ (vật lý hoặc VM) chạy các Pod |
| **Cluster** | Tập hợp nhiều Node |

### Quan hệ
```
Cluster → Node → Pod → Container
Deployment → ReplicaSet → Pod
```

### Lệnh cơ bản
```bash
kubectl cluster-info              # Thông tin cluster
kubectl get nodes                 # Liệt kê Node
kubectl get all                   # Xem tất cả resource
```

---

## Bài 2: Self-Healing

K8s tự phục hồi khi Pod chết. Deployment đảm bảo luôn đủ số Pod (replicas).

```bash
# Xóa Pod → K8s tự tạo Pod mới
kubectl delete pod <pod-name>
kubectl get pods                  # Pod mới xuất hiện ngay
```

---

## Bài 3: Scale

Tăng/giảm số Pod bằng 1 lệnh.

```bash
kubectl scale deployment hello-k8s --replicas=4    # Tăng lên 4 Pod
kubectl scale deployment hello-k8s --replicas=1    # Giảm về 1 Pod
kubectl get pods                                    # Kiểm tra
```

---

## Bài 4: Xem Logs

```bash
kubectl logs <pod-name>            # Xem log 1 Pod
kubectl logs -f <pod-name>         # Xem log realtime (Ctrl+C thoát)
kubectl logs <pod-name> --tail=50  # 50 dòng log cuối
kubectl logs -l app=hello-k8s     # Log tất cả Pod có label
```

---

## Bài 5: Rolling Update

Cập nhật app mà KHÔNG downtime. K8s tạo Pod mới → xóa Pod cũ dần dần.

```bash
# Build image mới
docker build -t hello-k8s:2.0.0 .

# Update deployment
kubectl set image deployment/hello-k8s hello-k8s=hello-k8s:2.0.0

# Theo dõi tiến trình
kubectl rollout status deployment/hello-k8s
```

---

## Bài 6: Rollback

Quay lại version trước khi version mới bị lỗi.

```bash
kubectl rollout undo deployment/hello-k8s              # Rollback về version trước
kubectl rollout history deployment/hello-k8s            # Xem lịch sử
kubectl rollout undo deployment/hello-k8s --to-revision=2  # Rollback về revision cụ thể
```

---

# Phần 2: Trung bình

## Bài 7: ConfigMap & Secret

### ConfigMap — config không nhạy cảm
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: hello-k8s-config
data:
  APP_ENV: "production"              # key: value
  APP_MESSAGE: "Hello from ConfigMap!"
```

### Secret — dữ liệu nhạy cảm (password, API key)
```yaml
apiVersion: v1
kind: Secret
metadata:
  name: hello-k8s-secret
type: Opaque
stringData:                           # plain text (K8s tự encode base64)
  DB_PASSWORD: "mySecretPassword123"
  API_KEY: "sk-abc123xyz"
```

### Inject vào Pod (trong deployment.yaml)
```yaml
envFrom:
  - configMapRef:
      name: hello-k8s-config         # Tất cả key → env var
  - secretRef:
      name: hello-k8s-secret
```

### Lệnh
```bash
kubectl get configmap                 # Liệt kê ConfigMap
kubectl get secret                    # Liệt kê Secret
kubectl describe configmap <name>     # Xem chi tiết
kubectl get secret <name> -o yaml     # Xem (giá trị bị base64)
```

### So sánh
| | ConfigMap | Secret |
|---|---|---|
| **Dùng cho** | Config thường (URL, tên app) | Dữ liệu nhạy cảm (password, key) |
| **Lưu trữ** | Plain text | Base64 encoded |
| **Đổi config** | Update ConfigMap + restart Pod, KHÔNG cần build lại image |

---

## Bài 8: Namespace

Namespace = **phòng riêng** trong cluster. Tách biệt resource giữa các môi trường/team.

```
Cluster
├── namespace: default     → app mặc định
├── namespace: dev         → môi trường phát triển
├── namespace: staging     → môi trường kiểm thử
├── namespace: production  → môi trường chạy thật
└── namespace: kube-system → hệ thống K8s
```

### Tạo namespace
```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: dev
  labels:
    environment: development
```

### Lệnh
```bash
kubectl get namespaces                    # Liệt kê namespace
kubectl get pods -n dev                   # Xem Pod trong namespace dev
kubectl get all -n staging                # Xem tất cả trong staging
kubectl get pods --all-namespaces         # Xem Pod trên mọi namespace
kubectl apply -f file.yaml -n dev        # Deploy vào namespace cụ thể
kubectl delete namespace dev              # Xóa namespace (xóa hết resource bên trong!)
```

### Điểm quan trọng
- Cùng 1 image, deploy vào nhiều namespace với config khác nhau
- Resource trong namespace này KHÔNG thấy namespace khác
- Xóa namespace = xóa hết mọi thứ bên trong

---

## Bài 9: Ingress

Ingress = **cổng chính** của cluster, điều hướng traffic theo domain/path.

```
Thay vì NodePort (mỗi app 1 port):    Ingress (cùng port 80, phân biệt bằng domain):
localhost:30080 → app1                  myapp.local         → app1
localhost:30081 → app2                  dev.myapp.local     → app2
localhost:30082 → app3                  staging.myapp.local → app3
```

### Cài Ingress Controller (NGINX)
```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.9.6/deploy/static/provider/cloud/deploy.yaml
```

### Ingress YAML
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: hello-k8s-ingress
spec:
  ingressClassName: nginx              # Dùng NGINX Ingress Controller
  rules:
    - host: myapp.local                # Domain
      http:
        paths:
          - path: /                    # Path
            pathType: Prefix
            backend:
              service:
                name: hello-k8s        # Service đích
                port:
                  number: 80
```

### Luồng traffic
```
User → Ingress Controller (port 80) → Service → Pod
         ↓ kiểm tra Host header
         ├── myapp.local         → Service (default)
         ├── dev.myapp.local     → Service (dev)
         └── staging.myapp.local → Service (staging)
```

### 2 kiểu routing
| Kiểu | Ví dụ | Giải thích |
|---|---|---|
| **Host-based** | `dev.myapp.local` vs `staging.myapp.local` | Phân biệt bằng domain |
| **Path-based** | `myapp.local/api` vs `myapp.local/web` | Phân biệt bằng path |

---

## Bài 10: Persistent Volume (PV)

Pod chết → mất dữ liệu. PV giữ dữ liệu vĩnh viễn.

```
Không có PV:                     Có PV:
Pod chết → MẤT dữ liệu           Pod chết → dữ liệu VẪN CÒN
Pod mới  → trống trơn            Pod mới  → mount PV → đọc lại được
```

### PersistentVolumeClaim (PVC) — yêu cầu cấp ổ đĩa
```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: hello-k8s-data
spec:
  accessModes:
    - ReadWriteOnce                # 1 Node đọc/ghi
  resources:
    requests:
      storage: 100Mi               # Dung lượng 100 MB
  storageClassName: hostpath       # Loại storage (Docker Desktop: hostpath)
```

### Mount vào Pod (trong deployment.yaml)
```yaml
containers:
  - name: app
    volumeMounts:
      - name: data-volume
        mountPath: /app/data       # Thư mục trong container
volumes:
  - name: data-volume
    persistentVolumeClaim:
      claimName: hello-k8s-data    # Tên PVC
```

### Access Modes
| Mode | Ý nghĩa | Dùng khi |
|---|---|---|
| `ReadWriteOnce` (RWO) | 1 Node đọc/ghi | Database, file storage |
| `ReadOnlyMany` (ROX) | Nhiều Node chỉ đọc | Config files, static assets |
| `ReadWriteMany` (RWX) | Nhiều Node đọc/ghi | Shared storage (cần NFS/EFS) |

### Reclaim Policy
| Policy | Khi xóa PVC | Dùng khi |
|---|---|---|
| `Delete` | Xóa PV luôn (mất dữ liệu) | Mặc định |
| `Retain` | Giữ PV lại | Production |

### Quan hệ
```
Pod → PVC (yêu cầu) → PV (ổ đĩa ảo) → Ổ đĩa thật
```

### Lệnh
```bash
kubectl get pvc                    # Xem PVC
kubectl get pv                     # Xem PV
kubectl describe pvc <name>        # Chi tiết PVC
```

---

# Phần 3: Nâng cao

## Bài 11: HPA (Horizontal Pod Autoscaler)

Tự động tăng/giảm số Pod dựa theo CPU/RAM.

```
CPU > ngưỡng → tự thêm Pod
CPU < ngưỡng → tự giảm Pod
```

### Cài Metrics Server (bắt buộc)
```bash
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

# Docker Desktop cần thêm flag
kubectl patch deployment metrics-server -n kube-system --type='json' \
  -p='[{"op": "add", "path": "/spec/template/spec/containers/0/args/-", "value": "--kubelet-insecure-tls"}]'
```

### HPA YAML
```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: hello-k8s-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: hello-k8s              # Deployment cần autoscale
  minReplicas: 1                  # Tối thiểu 1 Pod
  maxReplicas: 5                  # Tối đa 5 Pod
  metrics:
    - type: Resource
      resource:
        name: cpu
        target:
          type: Utilization
          averageUtilization: 50   # Ngưỡng CPU 50%
```

### Lệnh
```bash
kubectl get hpa                    # Xem trạng thái HPA
kubectl top pods                   # Xem CPU/RAM từng Pod
kubectl top nodes                  # Xem CPU/RAM từng Node
```

---

## Bài 12: Job & CronJob

### Job — chạy task 1 lần rồi dừng
```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: backup-job
spec:
  backoffLimit: 3                  # Retry tối đa 3 lần nếu fail
  template:
    spec:
      containers:
        - name: backup
          image: busybox:1.36
          command: ["/bin/sh", "-c"]
          args:
            - |
              echo "Backup started..."
              sleep 5
              echo "Backup done!"
      restartPolicy: Never         # Không restart khi xong
```

### CronJob — chạy theo lịch
```yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: backup-cronjob
spec:
  schedule: "0 2 * * *"           # Chạy lúc 2:00 AM mỗi ngày
  # ┌───────── phút (0-59)
  # │ ┌───────── giờ (0-23)
  # │ │ ┌───────── ngày trong tháng (1-31)
  # │ │ │ ┌───────── tháng (1-12)
  # │ │ │ │ ┌───────── ngày trong tuần (0-6, 0=CN)
  # * * * * *
  successfulJobsHistoryLimit: 3    # Giữ 3 Job thành công
  failedJobsHistoryLimit: 1        # Giữ 1 Job thất bại
  jobTemplate:
    spec:
      template:
        spec:
          containers:
            - name: backup
              image: busybox:1.36
              command: ["/bin/sh", "-c"]
              args: ["echo Backup at $(date)"]
          restartPolicy: OnFailure
```

### Schedule ví dụ
| Schedule | Ý nghĩa |
|---|---|
| `*/5 * * * *` | Mỗi 5 phút |
| `0 * * * *` | Mỗi giờ |
| `0 2 * * *` | 2:00 AM mỗi ngày |
| `0 0 * * 0` | 0:00 mỗi Chủ nhật |
| `0 0 1 * *` | Ngày 1 mỗi tháng |

### Lệnh
```bash
kubectl get jobs                   # Xem Jobs
kubectl get cronjobs               # Xem CronJobs
kubectl logs job/<job-name>        # Xem log Job
kubectl delete job <name>          # Xóa Job
```

### So sánh
| | Job | CronJob |
|---|---|---|
| **Chạy** | 1 lần | Theo lịch |
| **Dùng cho** | Migration, backup 1 lần | Backup định kỳ, cleanup |
| **Status** | Complete / Failed | Tạo Job mới mỗi lần |

---

## Bài 13: Network Policy

Firewall cho Pod. Mặc định Pod nói chuyện tự do. NetworkPolicy giới hạn.

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: hello-k8s-netpol
spec:
  podSelector:
    matchLabels:
      app: hello-k8s              # Áp dụng cho Pod nào

  policyTypes:
    - Ingress                      # Kiểm soát traffic ĐI VÀO

  ingress:
    - from:
        - namespaceSelector:       # Cho phép từ namespace cụ thể
            matchLabels:
              kubernetes.io/metadata.name: ingress-nginx
      ports:
        - protocol: TCP
          port: 8080               # Chỉ port 8080

    - from:
        - podSelector: {}          # Cho phép từ cùng namespace
      ports:
        - protocol: TCP
          port: 8080
```

### Lưu ý
- Cần CNI plugin hỗ trợ (Calico, Cilium) để enforce
- Docker Desktop mặc định KHÔNG enforce NetworkPolicy

---

## Bài 14: Helm

Package manager cho K8s. Đóng gói YAML thành chart.

### Cấu trúc Chart
```
chart/
├── Chart.yaml          # Thông tin chart (tên, version)
├── values.yaml         # Config mặc định (replicas, image, port...)
└── templates/          # YAML templates dùng {{ .Values.xxx }}
    ├── deployment.yaml
    ├── service.yaml
    ├── configmap.yaml
    └── secret.yaml
```

### values.yaml — tất cả config ở 1 chỗ
```yaml
replicaCount: 2
image:
  repository: hello-k8s
  tag: "4.0.0"
config:
  APP_ENV: "production"
  APP_MESSAGE: "Hello from Helm!"
service:
  type: NodePort
  port: 80
  targetPort: 8080
  nodePort: 30090
```

### Template dùng {{ .Values.xxx }}
```yaml
# templates/deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}
spec:
  replicas: {{ .Values.replicaCount }}
  ...
    containers:
      - image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
```

### Lệnh Helm
```bash
# Cài app
helm install my-app ./chart

# Preview trước khi cài (không deploy thật)
helm template my-app ./chart

# Update app
helm upgrade my-app ./chart
helm upgrade my-app ./chart --set replicaCount=3   # Override value

# Rollback
helm rollback my-app 1             # Về revision 1

# Xem thông tin
helm list                          # Danh sách releases
helm history my-app                # Lịch sử release

# Gỡ cài đặt (xóa sạch)
helm uninstall my-app

# Thêm repo
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update
helm search repo nginx             # Tìm chart
```

### Deploy cho nhiều môi trường
```bash
helm install my-app ./chart -f values-dev.yaml        # Dev
helm install my-app ./chart -f values-staging.yaml     # Staging
helm install my-app ./chart -f values-prod.yaml        # Production
```

---

# Phần 4: Chuyên sâu

## Bài 15: StatefulSet

Cho app có trạng thái (database, Kafka, Redis cluster).

### StatefulSet vs Deployment
| | Deployment | StatefulSet |
|---|---|---|
| **Tên Pod** | Random: `app-x7k2j` | Cố định: `mysql-0, mysql-1` |
| **Khởi động** | Cùng lúc | Theo thứ tự (0 → 1 → 2) |
| **PVC** | Chia sẻ | Mỗi Pod có PVC RIÊNG |
| **Dùng cho** | Web app, API | Database, message queue |

### StatefulSet YAML
```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: mysql
spec:
  serviceName: mysql               # BẮT BUỘC: Headless Service
  replicas: 2
  selector:
    matchLabels:
      app: mysql
  template:
    metadata:
      labels:
        app: mysql
    spec:
      containers:
        - name: mysql
          image: mysql:8.0
          ports:
            - containerPort: 3306
          volumeMounts:
            - name: mysql-data
              mountPath: /var/lib/mysql

  # Mỗi Pod tự động có PVC riêng
  volumeClaimTemplates:
    - metadata:
        name: mysql-data
      spec:
        accessModes: ["ReadWriteOnce"]
        resources:
          requests:
            storage: 200Mi
```

### Headless Service (bắt buộc cho StatefulSet)
```yaml
apiVersion: v1
kind: Service
metadata:
  name: mysql
spec:
  clusterIP: None                  # None = Headless
  selector:
    app: mysql
  ports:
    - port: 3306

# DNS:
# mysql-0.mysql.default.svc.cluster.local → Pod mysql-0
# mysql-1.mysql.default.svc.cluster.local → Pod mysql-1
```

---

## Bài 16: DaemonSet

Chạy đúng 1 Pod trên MỖI Node. Thêm Node → tự thêm Pod.

```yaml
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: log-collector
spec:
  selector:
    matchLabels:
      app: log-collector
  template:
    metadata:
      labels:
        app: log-collector
    spec:
      containers:
        - name: log-collector
          image: fluentd:latest
      # Cho phép chạy trên master node
      tolerations:
        - key: node-role.kubernetes.io/control-plane
          operator: Exists
          effect: NoSchedule
```

### Dùng cho
- Log collector (Fluentd, Filebeat)
- Monitoring agent (Prometheus node-exporter)
- Network plugin (Calico, Cilium)

### Lệnh
```bash
kubectl get daemonset              # Xem DaemonSet
kubectl get pods -o wide           # Xem Pod chạy trên Node nào
```

---

## Bài 17: Init Container & Sidecar

### Init Container — chạy TRƯỚC app
```yaml
initContainers:
  - name: wait-for-db
    image: busybox:1.36
    command: ["sh", "-c", "until nslookup mysql; do sleep 2; done"]
    # Đợi MySQL sẵn sàng trước khi app start
```

### Sidecar — chạy SONG SONG với app
```yaml
containers:
  # App chính
  - name: app
    image: hello-k8s:4.0.0
    volumeMounts:
      - name: logs
        mountPath: /var/log/app

  # Sidecar: ship log
  - name: log-shipper
    image: fluentd:latest
    volumeMounts:
      - name: logs
        mountPath: /var/log/app    # Đọc log từ app
```

### Luồng
```
Init Container 1 → chạy xong → thoát
Init Container 2 → chạy xong → thoát
     ↓ tất cả init thành công
App Container     → chạy mãi
Sidecar Container → chạy mãi (song song với app)
```

---

## Bài 18: RBAC (Role-Based Access Control)

Phân quyền: **ai** được làm **gì** trên **resource nào**.

### 3 thành phần

```
ServiceAccount (ai)  →  RoleBinding (gắn kết)  →  Role (quyền gì)
```

### Role — định nghĩa quyền trong 1 namespace
```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: dev-role
  namespace: dev
rules:
  - apiGroups: [""]
    resources: ["pods"]
    verbs: ["get", "list", "watch"]    # Chỉ xem, không tạo/xóa
  - apiGroups: [""]
    resources: ["pods/log"]
    verbs: ["get"]
```

### ClusterRole — quyền trên TOÀN cluster
```yaml
kind: ClusterRole                      # Không có namespace
```

### RoleBinding — gắn Role vào user/ServiceAccount
```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: dev-rolebinding
  namespace: dev
subjects:
  - kind: ServiceAccount
    name: dev-user
    namespace: dev
roleRef:
  kind: Role
  name: dev-role
  apiGroup: rbac.authorization.k8s.io
```

### Verbs (hành động)
| Verb | Ý nghĩa |
|---|---|
| `get` | Xem 1 resource |
| `list` | Liệt kê nhiều resource |
| `watch` | Theo dõi realtime |
| `create` | Tạo mới |
| `update` | Cập nhật |
| `patch` | Sửa 1 phần |
| `delete` | Xóa |

### Kiểm tra quyền
```bash
kubectl auth can-i get pods -n dev --as=system:serviceaccount:dev:dev-user
# yes hoặc no
```

---

## Bài 19: Resource Quotas & LimitRange

### ResourceQuota — giới hạn TỔNG cho namespace
```yaml
apiVersion: v1
kind: ResourceQuota
metadata:
  name: dev-quota
  namespace: dev
spec:
  hard:
    requests.cpu: "1"              # Tổng CPU requests max 1 core
    requests.memory: "1Gi"         # Tổng RAM requests max 1 GB
    limits.cpu: "2"
    limits.memory: "2Gi"
    pods: "5"                      # Max 5 Pods
    services: "3"                  # Max 3 Services
```

### LimitRange — giới hạn MỖI container + đặt default
```yaml
apiVersion: v1
kind: LimitRange
metadata:
  name: dev-limit-range
  namespace: dev
spec:
  limits:
    - type: Container
      default:                     # Default limits (nếu Pod không khai báo)
        cpu: "500m"
        memory: "256Mi"
      defaultRequest:              # Default requests
        cpu: "100m"
        memory: "128Mi"
      max:                         # Max per container
        cpu: "1"
        memory: "512Mi"
      min:                         # Min per container
        cpu: "50m"
        memory: "64Mi"
```

### Lệnh
```bash
kubectl describe resourcequota -n dev     # Xem quota (Used vs Hard)
kubectl describe limitrange -n dev         # Xem limit range
```

---

## Bài 20: Taints & Tolerations

Kiểm soát Pod chạy trên Node nào.

**Taint** = đánh dấu Node → ngăn Pod chạy.
**Toleration** = Pod chịu được Taint → được phép chạy.

### Taint Node
```bash
# Thêm taint
kubectl taint nodes <node> dedicated=database:NoSchedule

# Gỡ taint (thêm dấu - ở cuối)
kubectl taint nodes <node> dedicated=database:NoSchedule-
```

### 3 loại Effect
| Effect | Ý nghĩa |
|---|---|
| `NoSchedule` | Pod mới KHÔNG được schedule lên Node |
| `PreferNoSchedule` | Cố gắng không schedule, nhưng được nếu không còn Node khác |
| `NoExecute` | Pod đang chạy cũng bị ĐUỔI ra |

### Toleration trong Pod
```yaml
tolerations:
  - key: "dedicated"
    operator: "Equal"
    value: "database"
    effect: "NoSchedule"
```

### Ví dụ thực tế
```
Node GPU  → taint "gpu=true:NoSchedule"  → chỉ ML Pod chạy
Node SSD  → taint "ssd=true:NoSchedule"  → chỉ DB Pod chạy
Master    → taint "NoSchedule"           → app không chạy trên master
```

---

# Phần 5: Production

## Bài 21: Monitoring (Prometheus + Grafana)

### Stack
```
App → Prometheus (thu thập metrics) → Grafana (dashboard) → Alert (Slack/email)
```

### Cài bằng Helm
```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

helm install prometheus prometheus-community/kube-prometheus-stack \
  --namespace monitoring --create-namespace \
  --set grafana.adminPassword=admin123 \
  --set grafana.service.type=NodePort \
  --set grafana.service.nodePort=30030
```

### Thành phần
| Thành phần | Vai trò |
|---|---|
| **Prometheus** | Thu thập metrics (CPU, RAM, requests) |
| **Grafana** | Dashboard hiển thị metrics |
| **Alertmanager** | Gửi cảnh báo (Slack, email) |
| **kube-state-metrics** | Metrics về K8s resources |
| **node-exporter** | Metrics về Node (CPU, disk) |

### Truy cập
- Grafana: http://localhost:30030 (admin / admin123)
- Dashboard có sẵn: Kubernetes / Compute Resources / Namespace

---

## Bài 22: GitOps (ArgoCD)

### Luồng GitOps
```
Dev push code → Git → ArgoCD phát hiện → Tự động deploy lên K8s
```

### Cài ArgoCD
```bash
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# Lấy mật khẩu admin
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d

# Mở UI
kubectl patch svc argocd-server -n argocd -p '{"spec": {"type": "NodePort", "ports": [{"port": 443, "targetPort": 8080, "nodePort": 30040}]}}'
```

### ArgoCD Application
```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: hello-k8s
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/yourname/repo.git    # Git repo
    targetRevision: HEAD                                # Branch
    path: k8s                                           # Thư mục YAML
  destination:
    server: https://kubernetes.default.svc              # Cluster
    namespace: default
  syncPolicy:
    automated:
      prune: true          # Xóa resource nếu bị xóa trong Git
      selfHeal: true       # Ai sửa trực tiếp K8s → ArgoCD sửa lại
```

### Tính năng
| Tính năng | Giải thích |
|---|---|
| **Auto Sync** | Git thay đổi → tự deploy |
| **Self Heal** | Ai sửa K8s trực tiếp → ArgoCD sửa lại theo Git |
| **Rollback** | Quay lại version cũ trên UI |
| **Multi-cluster** | Quản lý nhiều cluster từ 1 ArgoCD |

---

## Bài 23: Service Mesh (Istio)

### Istio là gì?
Quản lý traffic giữa microservices. Tự inject sidecar proxy (Envoy) vào mỗi Pod.

### Cài Istio
```bash
# Download
curl -L https://istio.io/downloadIstio | sh -

# Cài lên cluster
istioctl install --set profile=demo -y

# Bật sidecar injection cho namespace
kubectl label namespace default istio-injection=enabled
```

### VirtualService — điều hướng traffic
```yaml
apiVersion: networking.istio.io/v1beta1
kind: VirtualService
metadata:
  name: hello-k8s-vs
spec:
  hosts:
    - hello-k8s
  http:
    - route:
        - destination:
            host: hello-k8s
      timeout: 5s                  # Timeout 5s
      retries:
        attempts: 3                # Retry 3 lần
        retryOn: 5xx               # Khi lỗi 5xx
```

### DestinationRule — circuit breaker, mTLS
```yaml
apiVersion: networking.istio.io/v1beta1
kind: DestinationRule
metadata:
  name: hello-k8s-dr
spec:
  host: hello-k8s
  trafficPolicy:
    outlierDetection:
      consecutive5xxErrors: 5      # 5 lỗi → loại Pod khỏi pool
      interval: 10s
      baseEjectionTime: 30s
    tls:
      mode: ISTIO_MUTUAL           # mTLS tự động
```

### Traffic Split (Canary Deploy)
```yaml
http:
  - route:
      - destination:
          host: hello-k8s
          subset: v1
        weight: 90                 # 90% traffic → v1
      - destination:
          host: hello-k8s
          subset: v2
        weight: 10                 # 10% traffic → v2
```

### Tính năng (KHÔNG CẦN SỬA CODE)
| Tính năng | Giải thích |
|---|---|
| **mTLS** | Encrypt traffic giữa services tự động |
| **Retry** | Tự retry khi lỗi |
| **Circuit Breaker** | Ngắt mạch khi service lỗi |
| **Traffic Split** | Canary deploy (90% v1, 10% v2) |
| **Observability** | Trace request qua nhiều services |

### Dashboard
- **Kiali** (service mesh graph): http://localhost:30050
- **Jaeger** (distributed tracing): port-forward 16686

---

# Tổng hợp toàn bộ

## Bảng tổng kết 23 bài

| Level | Bài | Chủ đề | Mục đích |
|---|---|---|---|
| Cơ bản | 1 | Pod, Deployment, Service | Chạy app trên K8s |
| Cơ bản | 2 | Self-Healing | K8s tự phục hồi khi Pod chết |
| Cơ bản | 3 | Scale | Tăng/giảm số Pod |
| Cơ bản | 4 | Logs | Xem log app |
| Cơ bản | 5 | Rolling Update | Update không downtime |
| Cơ bản | 6 | Rollback | Quay lại version cũ |
| Trung bình | 7 | ConfigMap & Secret | Config tách riêng code |
| Trung bình | 8 | Namespace | Tách môi trường dev/staging/prod |
| Trung bình | 9 | Ingress | 1 domain → nhiều Service |
| Trung bình | 10 | Persistent Volume | Dữ liệu không mất khi Pod chết |
| Nâng cao | 11 | HPA | Tự động scale theo CPU/RAM |
| Nâng cao | 12 | Job & CronJob | Task 1 lần / định kỳ |
| Nâng cao | 13 | Network Policy | Firewall giữa Pod |
| Nâng cao | 14 | Helm | Package manager cho K8s |
| Chuyên sâu | 15 | StatefulSet | App có trạng thái (database) |
| Chuyên sâu | 16 | DaemonSet | 1 Pod per Node |
| Chuyên sâu | 17 | Init & Sidecar | Container phụ trợ |
| Chuyên sâu | 18 | RBAC | Phân quyền |
| Chuyên sâu | 19 | Resource Quotas | Giới hạn tài nguyên |
| Chuyên sâu | 20 | Taints & Tolerations | Kiểm soát Pod trên Node nào |
| Production | 21 | Prometheus + Grafana | Monitoring |
| Production | 22 | ArgoCD | GitOps (auto deploy từ Git) |
| Production | 23 | Istio | Service Mesh |

## Lệnh kubectl thường dùng

```bash
# Xem resource
kubectl get pods/svc/deploy/ingress/pvc/hpa/jobs/ns
kubectl get all                              # Tất cả resource
kubectl get pods -o wide                     # Chi tiết (IP, Node)
kubectl get pods --all-namespaces            # Mọi namespace
kubectl get pods -l app=hello-k8s            # Filter theo label

# Chi tiết & debug
kubectl describe pod <name>                  # Chi tiết Pod
kubectl logs <pod> [-c container] [-f]       # Xem log
kubectl exec -it <pod> -- /bin/sh            # Vào shell container
kubectl top pods/nodes                       # Xem CPU/RAM

# Tạo & xóa
kubectl apply -f file.yaml                   # Tạo/update resource
kubectl delete -f file.yaml                  # Xóa resource
kubectl delete pod <name>                    # Xóa Pod

# Update
kubectl set image deploy/<name> <container>=<image>   # Update image
kubectl rollout status deploy/<name>                   # Theo dõi rollout
kubectl rollout undo deploy/<name>                     # Rollback
kubectl rollout restart deploy/<name>                  # Restart

# Scale
kubectl scale deploy/<name> --replicas=3               # Scale

# Namespace
kubectl apply -f file.yaml -n <namespace>              # Deploy vào namespace
kubectl config set-context --current --namespace=dev   # Đổi default namespace
```

## Cấu trúc project

```
java-k8s/
├── pom.xml                              # Maven config
├── Dockerfile                           # Multi-stage Docker build
├── .gitignore
├── step_build_deploy.md                 # Hướng dẫn build & deploy
├── k8s_document.md                      # Tài liệu K8s (file này)
├── src/main/java/com/example/hello/
│   ├── HelloApplication.java            # Spring Boot main class
│   └── HelloController.java             # REST API controller
├── src/main/resources/
│   └── application.yaml                 # Spring Boot config
├── chart/                               # Helm chart
│   ├── Chart.yaml
│   ├── values.yaml
│   └── templates/
│       ├── deployment.yaml
│       ├── service.yaml
│       ├── configmap.yaml
│       └── secret.yaml
└── k8s/
    ├── deployment.yaml                  # Deployment config
    ├── service.yaml                     # NodePort Service
    ├── service-clusterip.yaml           # ClusterIP Service
    ├── configmap.yaml                   # ConfigMap
    ├── configmap-dev.yaml               # ConfigMap cho dev
    ├── configmap-staging.yaml           # ConfigMap cho staging
    ├── secret.yaml                      # Secret
    ├── pvc.yaml                         # Persistent Volume Claim
    ├── hpa.yaml                         # Horizontal Pod Autoscaler
    ├── job.yaml                         # Job
    ├── cronjob.yaml                     # CronJob
    ├── network-policy.yaml              # Network Policy
    ├── ingress.yaml                     # Ingress (default)
    ├── ingress-dev.yaml                 # Ingress (dev)
    ├── ingress-staging.yaml             # Ingress (staging)
    ├── namespace-dev.yaml               # Namespace dev
    ├── namespace-staging.yaml           # Namespace staging
    └── advanced/
        ├── statefulset.yaml             # StatefulSet (MySQL)
        ├── headless-service.yaml        # Headless Service
        ├── daemonset.yaml               # DaemonSet
        ├── init-sidecar.yaml            # Init Container & Sidecar
        ├── rbac.yaml                    # RBAC
        ├── resource-quota.yaml          # Resource Quota & LimitRange
        ├── taints-tolerations.yaml      # Taints & Tolerations
        ├── argocd-app.yaml              # ArgoCD Application
        └── istio-traffic.yaml           # Istio VirtualService & DestinationRule
```
