# Dockerfile Repair Lab - Debugging Notes

## Overview
This document records the diagnosis, resolution, and verification steps taken to repair the broken Dockerfile and `.dockerignore` for the Node.js/Express application.

---

## 🔍 Root Cause Analysis across 5 Break Families

| Break Family | Original Broken State | Issue Identified | Resolution |
|---|---|---|---|
| **1. Base Image** | `FROM node:notfound` | `node:notfound` does not exist on Docker Hub / registry; causes immediate build resolution failure. | Updated to official lightweight Node LTS image: `node:18-alpine`. |
| **2. WORKDIR & Paths** | `COPY . .`<br>`WORKDIR /wrong` | Application files were copied before defining the working directory into default path, then changed to incorrect `/wrong` path. | Set `WORKDIR /app` prior to copying files. |
| **3. Dependency Installation** | `RUN npm install package-lock.json` | Attempted to fetch/install a non-existent package named `package-lock.json` instead of installing project dependencies. | Changed to `npm ci --omit=dev` for clean, deterministic dependency installation. |
| **4. Build Context & Exclusions** | `COPY missing-folder ./missing-folder`<br>`.dockerignore` had `src` excluded | `missing-folder` did not exist in repository; `.dockerignore` excluded the `src/` directory containing API routes and utils, leading to missing module runtime errors. | Removed invalid folder copy instruction; removed `src` from `.dockerignore` and added standard ignore patterns (`.git`, `node_modules`, etc.). |
| **5. Startup Command** | `CMD ["npm", "run", "production"]` | `package.json` does not contain a `production` script (only `start: "node app.js"`). | Corrected command to `CMD ["npm", "start"]`. |

---

## ⚡ Layer Caching & Build Optimization
1. **Layer Order**:
   - `package*.json` is copied first, followed by `RUN npm ci --omit=dev`.
   - Application source code (`COPY . .`) is copied afterwards.
   - This ensures Docker reuses the cached dependency layer unless `package.json` or `package-lock.json` changes.
2. **Lightweight Base Image**:
   - Using Alpine Linux (`node:18-alpine`) significantly reduces the image footprint compared to full Debian-based images.
3. **Clean `.dockerignore`**:
   - Excludes local `node_modules`, debug logs, Git metadata, and `.env` files from bloating the Docker build context.

---

## 📋 Dockerfile Comparison

### Before (Broken)
```dockerfile
FROM node:notfound

# Copy files first, then change directory
COPY . .
WORKDIR /wrong

# Broken dependency installation
RUN npm install package-lock.json

# Copying a folder that doesn't exist in the project
COPY missing-folder ./missing-folder

EXPOSE 8080

# Incorrect startup command
CMD ["npm", "run", "production"]
```

### After (Repaired & Optimized)
```dockerfile
FROM node:18-alpine

# Set working directory
WORKDIR /app

# Copy dependency manifests first for layer caching
COPY package*.json ./

# Install production dependencies
RUN npm ci --omit=dev

# Copy application source code
COPY . .

# Expose application port
EXPOSE 8080

# Define container startup command
CMD ["npm", "start"]
```

---

## 🛠️ Verification & Evidence

### 1. Build Output (`docker build -t app:fixed .`)
```text
#1 [internal] load build definition from Dockerfile
#1 transferring dockerfile: 366B done
#1 DONE 0.0s

#2 [internal] load metadata for docker.io/library/node:18-alpine
#2 DONE 2.1s

#3 [internal] load .dockerignore
#3 transferring context: 110B done
#3 DONE 0.0s

#4 [internal] load build context
#4 transferring context: 36.79kB 0.0s done
#4 DONE 0.1s

#5 [1/5] FROM docker.io/library/node:18-alpine
#6 [2/5] WORKDIR /app
#7 [3/5] COPY package*.json ./
#8 [4/5] RUN npm ci --omit=dev
#8 added 68 packages, and audited 69 packages in 2s
#8 DONE 2.5s
#9 [5/5] COPY . .
#10 naming to docker.io/library/app:fixed done
```

### 2. Runtime Execution (`docker run -p 8080:8080 app:fixed`)
```text
> dockerfile-repair-lab@1.0.0 start
> node app.js

Server is running on port 8080
```

### 3. Endpoint Checks
- `GET http://localhost:8080` -> HTTP 200 OK (Serves static web page)
- `GET http://localhost:8080/api/status` ->
```json
{
  "status": "ok",
  "timestamp": "2026-08-22T04:44:37.272Z",
  "environment": "development"
}
```
