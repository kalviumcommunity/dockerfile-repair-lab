# Dockerfile Debugging & Repair Notes

## 📌 Executive Summary
This document records the step-by-step diagnostic breakdown, repairs, build layer optimizations, and runtime validation for the containerized Node.js application in `dockerfile-repair-lab`.

---

## 🛑 Initial Failure Reproduction

Running `docker build -t app:broken .` failed at the very first instruction (`Step 1/6`):

```console
#1 [internal] load build definition from Dockerfile
#1 DONE 0.1s

#2 [internal] load metadata for docker.io/library/node:notfound
#2 ERROR: docker.io/library/node:notfound: not found
------
 > [internal] load metadata for docker.io/library/node:notfound:
------
Dockerfile:1
--------------------
   1 | >>> FROM node:notfound
--------------------
ERROR: failed to build: failed to solve: node:notfound: failed to resolve source metadata for docker.io/library/node:notfound: docker.io/library/node:notfound: not found
```

---

## 🔍 Detailed Diagnosis & Repair Across the 5 Break Families

### 1. Base Image Break Family
* **Original Instruction**: `FROM node:notfound`
* **Error**: `docker.io/library/node:notfound: not found`
* **Root Cause**: The tag `notfound` does not exist in the official Docker Hub `node` repository.
* **Repair**: Replaced with `FROM node:18-alpine`. Using an Alpine-based tag (`node:18-alpine`) provides an official, security-patched, lightweight base image (~170MB vs >1GB for standard node images).

---

### 2. WORKDIR & Layer Ordering Break Family
* **Original Instruction**:
  ```dockerfile
  COPY . .
  WORKDIR /wrong
  ```
* **Errors**:
  1. Files were copied into the default root directory `/` before changing directory to `/wrong`.
  2. `COPY . .` executed before dependency installation, invalidating Docker's build cache on every minor source code edit.
* **Root Cause**: Misplaced `WORKDIR` command and improper ordering of build layers.
* **Repair**:
  1. Defined `WORKDIR /app` at the top of the Dockerfile immediately after `FROM`.
  2. Structured layers for cache optimization:
     ```dockerfile
     COPY package*.json ./
     RUN npm ci --omit=dev
     COPY . .
     ```
  This ensures `npm ci` is re-run ONLY when `package.json` or `package-lock.json` changes.

---

### 3. Dependency Installation Break Family
* **Original Instruction**: `RUN npm install package-lock.json`
* **Error**: `npm ERR! 404 Not Found - package-lock.json is not in the npm registry`
* **Root Cause**: `npm install <name>` treats `package-lock.json` as an npm package name rather than utilizing the lockfile for dependency resolution.
* **Repair**: Changed instruction to `RUN npm ci --omit=dev`. `npm ci` enforces clean, deterministic installs directly from `package-lock.json` and `--omit=dev` skips unnecessary development dependencies in production.

---

### 4. Build Context & Exclusion (.dockerignore) Break Family
* **Original Instructions / Files**:
  * In `Dockerfile`: `COPY missing-folder ./missing-folder`
  * In `.dockerignore`: `src`
* **Errors**:
  1. `COPY failed: file not found in build context: missing-folder`
  2. App crashed at runtime with `Error: Cannot find module './src/routes'`.
* **Root Cause**:
  1. `missing-folder` did not exist in the source workspace.
  2. `src` was listed inside `.dockerignore`, causing Docker to exclude the application's source code routes from the build context.
* **Repair**:
  1. Removed `COPY missing-folder ./missing-folder` from `Dockerfile`.
  2. Removed `src` from `.dockerignore`. Added `.git`, `.gitignore`, `Dockerfile`, and `DEBUGGING-NOTES.md` to prevent context bloat.

---

### 5. Startup Command Break Family
* **Original Instruction**: `CMD ["npm", "run", "production"]`
* **Error**: `npm ERR! missing script: production`
* **Root Cause**: `package.json` only defines `"scripts": { "start": "node app.js" }`. There is no `"production"` script.
* **Repair**: Updated startup command to `CMD ["npm", "start"]`.

---

## ⚡ Repaired & Optimized Dockerfile

```dockerfile
# Use lightweight official Node.js base image
FROM node:18-alpine

# Set working directory inside container
WORKDIR /app

# Copy dependency definitions first to optimize layer caching
COPY package*.json ./

# Install production dependencies cleanly using package-lock.json
RUN npm ci --omit=dev

# Copy application source code
COPY . .

# Expose application port
EXPOSE 8080

# Define runtime startup command matching package.json
CMD ["npm", "start"]
```

---

## ✅ Build & Runtime Verification Evidence

### 1. Clean Build Execution (`docker build -t app:fixed .`)

```console
#0 building with "desktop-linux" instance using docker driver
#1 [internal] load build definition from Dockerfile
#1 DONE 0.0s
#2 [internal] load metadata for docker.io/library/node:18-alpine
#2 DONE 2.0s
#3 [internal] load .dockerignore
#3 DONE 0.0s
#4 [internal] load build context
#4 DONE 0.1s
#5 [1/5] FROM docker.io/library/node:18-alpine
#5 DONE 3.9s
#6 [2/5] WORKDIR /app
#6 DONE 0.1s
#7 [3/5] COPY package*.json ./
#7 DONE 0.0s
#8 [4/5] RUN npm ci --omit=dev
#8 added 68 packages, and audited 69 packages in 2s
#8 DONE 2.3s
#9 [5/5] COPY . .
#9 DONE 0.0s
#10 exporting to image
#10 naming to docker.io/library/app:fixed done
#10 DONE 0.8s
```

### 2. Runtime Execution (`docker run -p 8080:8080 app:fixed`)

```console
> dockerfile-repair-lab@1.0.0 start
> node app.js

Server is running on port 8080
```

HTTP Request Verification (`http://localhost:8080`):

```html
<!DOCTYPE html>
<html lang="en">
<head>
  <title>Dockerfile Repair Lab</title>
  ...
</head>
<body>
  <div class="card">
    <div class="status-badge">SUCCESS</div>
    <h1>Docker Repair Lab</h1>
    <p>If you can see this page, your Docker container built clean and started up properly! 🎉</p>
    <p><span class="code">docker build</span> and <span class="code">docker run</span> verified.</p>
  </div>
</body>
</html>
```

All 5 break families resolved, layer caching optimized, build clean, and application running successfully!
