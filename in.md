

## 1. Pre-Recording Setup

### Screen & Terminal Setup
- Resolution: **1920x1080**
- Terminal font size: Press `Ctrl + Shift + +` twice to enlarge text
- Screen recorder shortcut: `Ctrl + Alt + Shift + R` (GNOME) or OBS Studio

### Browser Tabs to Open Before Starting
1. **GitHub Repository:** `https://github.com/AdityaPatra-dev/DevPulse`
2. **Local Application:** `http://localhost/`
3. **Grafana Dashboard:** `http://localhost:3000/` *(Login: `admin` / `devpulse_admin`)*
4. **Prometheus Targets:** `http://localhost:9090/targets`
5. **GitHub Actions:** `https://github.com/AdityaPatra-dev/DevPulse/actions`
6. **GHCR Packages:** `https://github.com/AdityaPatra-dev/DevPulse/pkgs/container/DevPulse`

---

## 2. Step-by-Step Recording Flow

### Step 1: Introduction & Architecture (0:00 – 1:00)
- **Show on screen:** GitHub repository `README.md` (architecture diagram section)
- **Speak:**
  - Name, Roll Number, Branch & Year
  - Track declaration: **Track B — Watch It** (Observability & Chaos Engineering)
  - Brief summary: DevPulse is a cloud-native incident and status tracking service
  - State stack: FastAPI backend, PostgreSQL 16, Nginx reverse proxy, Prometheus, Grafana

---

### Step 2: Local VM Demonstration (1:00 – 2:15)
- **Show on screen:** Host Terminal
- **Action:** SSH into local KVM Ubuntu VM:
  ```bash
  ssh devpulse-vm
  # or: ssh -i ~/.ssh/id_ed25519 aditya@192.168.122.27
  ```
- **Run inside the VM:**
  ```bash
  sudo ufw status verbose
  sudo systemctl status devpulse-maintenance
  cat /var/log/devpulse_disk_usage.log | tail -n 5
  ```
- **Speak:**
  - Passwordless SSH login using an `ed25519` key
  - UFW default-deny policy permitting only SSH
  - Background systemd maintenance daemon with auto-restart policy
  - Scheduled crontab disk usage logging

---

### Step 3: Containerization & Web Application (2:15 – 3:45)
- **Show on screen:** Terminal in `DevPulse/` directory
- **Run:**
  ```bash
  # Show slim image size (78 MB)
  docker images | grep devpulse

  # Show non-root user execution
  docker exec devpulse_app whoami
  docker exec devpulse_app id

  # Show Compose stack
  docker compose ps
  ```
- **Switch to browser tab:** `http://localhost/`
  1. Click **"Register Service"** $\to$ Name: `Payment-Gateway`, URL: `https://pay.internal` $\to$ Save
  2. Click **"Report Incident"** $\to$ Select `Payment-Gateway`, Title: `504 Gateway Timeout`, Severity: `Critical` $\to$ Submit
  3. Click **"Resolve"** on the incident card $\to$ badge turns green
- **Speak:**
  - Multi-stage Docker build reduced image from 1.1 GB to **78 MB**
  - Container runs securely under non-root numeric UID `10001` (`appuser`)
  - Live SPA allows registering services, creating incidents, and resolving them in real time

---

### Step 4: CI/CD Pipeline & Registry (3:45 – 4:45)
- **Show on screen:** Browser tab `GitHub Actions`
- **Show:** The two pipeline jobs: `test` (flake8 + pytest) and `build-and-push` (Docker Buildx)
- **Switch to browser tab:** `GHCR Packages`
- **Show:** Container tags: both `latest` and immutable commit-SHA (`sha-9bcb8ef`)
- **Speak:**
  - Automated tests gate Docker builds; failures abort publishing
  - Commit-SHA tag ensures reproducibility and prevents unintended cache drift

---

### Step 5: Track B Observability & Live Chaos Test (4:45 – 6:45)
- **Show on screen:** Browser tab `Grafana` (`http://localhost:3000/`)
- **Explain the 4 panels:**
  1. **HTTP Request Rate:** `sum(rate(http_requests_total[1m]))` (throughput in req/s)
  2. **HTTP Error Rate:** `sum(rate(http_requests_total{status=~"5.."}[1m]))` (5xx errors)
  3. **p95 Latency:** `histogram_quantile(0.95, ...)` (latency distribution)
  4. **Container Memory:** `container_memory_usage_bytes` via cAdvisor

#### Execute Chaos Test Live:
1. **In terminal, stop the app:**
   ```bash
   docker stop devpulse_app
   ```
2. **Switch to browser:**
   - In **Prometheus Targets** (`http://localhost:9090/targets`): Refresh $\to$ `app:8000` shows **`DOWN`**
   - In **Prometheus Alerts** (`http://localhost:9090/alerts`): `DevPulseAppDown` transitions to **`Firing`**
   - In **Grafana**: Request rate drops to 0
3. **In terminal, recover the app:**
   ```bash
   docker start devpulse_app
   ```
4. **Switch to browser:**
   - Refresh Prometheus $\to$ target returns to **`UP`**
   - Alert resolves, live metrics resume in Grafana
- **Speak:**
  - Dashboard is provisioned as code via declarative YAML and JSON
  - Killing container triggers scrape failure, target goes DOWN, alert fires
  - Restarting container passes `/healthz` check, target recovers to UP, alert resolves

---

### Step 6: Breakage Solved & AWS Teardown (6:45 – 8:00)
- **Show on screen:** File manager / image viewer showing:
  - `screenshots/07_aws_security_group_rules.png`
  - `screenshots/15_aws_ec2_teardown.png`
- **Speak:**
  - **Breakage 1:** Fedora 44 Kernel 7.2 `legacy_tiocsti=0` blocked TTY command injection $\to$ solved with ed25519 SSH keys
  - **Breakage 2:** AWS `t3.micro` 1 GB RAM crashed with OOM during build $\to$ solved with 2 GB swapfile and pre-built Docker images
  - **Teardown:** Terminated EC2 instance, deleted EBS volume and security group in `ap-south-1` (Mumbai) $\to$ $0.00 residual cost

---

## 3. Post-Recording Steps

1. Stop recording: Press `Ctrl + Alt + Shift + R`
2. Check video file: Verify audio is clear and terminal text is legible
3. Upload video to **Google Drive** or **YouTube (Unlisted)**
4. Set permissions: **"Anyone with the link can view"**
5. Verify in a **Private / Incognito window** to confirm playback without login
6. Paste the share link into **"Demo video link"** on Page 1 of `GFG_KIIT_CloudDevOps_Project_Report_TEMPLATE.docx`

